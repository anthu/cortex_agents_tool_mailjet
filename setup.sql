-- Setup Instructions for Mailjet Email Custom Tool
-- Execute these commands in your Snowflake environment

-- Adapt your role to Snowflake Intelligence Users if needed
SET MAILJET_API_KEY = '<mailjet API key>';
SET MAILJET_SECRET_KEY = '<mailjet secret key>';
SET SNOWFLAKE_INTELLIGENCE_ROLE = 'PUBLIC';
SET TARGET_DATABASE = 'SNOWFLAKE_INTELLIGENCE';
SET TARGET_SCHEMA = 'TOOLS';

-- Used for the tests below - use verified email addresses from the Mailjet console
SET TEST_FROM_EMAIL = 'noreply@yourcompany.com';
SET TEST_TO_EMAIL = 'test@example.com';


-- 1. Create a database for custom tools (if not exists)
CREATE DATABASE IF NOT EXISTS IDENTIFIER($TARGET_DATABASE);
GRANT USAGE ON DATABASE IDENTIFIER($TARGET_DATABASE) TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);
USE DATABASE IDENTIFIER($TARGET_DATABASE);

-- 2. Create schema for custom procedures
CREATE SCHEMA IF NOT EXISTS IDENTIFIER($TARGET_SCHEMA);
GRANT USAGE ON SCHEMA IDENTIFIER($TARGET_SCHEMA) TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);
USE SCHEMA IDENTIFIER($TARGET_SCHEMA);


-- 3. Create Snowflake Secrets for Mailjet API Keys (RECOMMENDED METHOD)

-- Create the API key secret (requires appropriate privileges)
CREATE SECRET IF NOT EXISTS MAILJET_API_KEY
TYPE = GENERIC_STRING
SECRET_STRING = $MAILJET_API_KEY
COMMENT = 'API key for Mailjet email service';

-- Create the secret key secret (requires appropriate privileges)
CREATE SECRET IF NOT EXISTS MAILJET_SECRET_KEY
TYPE = GENERIC_STRING
SECRET_STRING = $MAILJET_SECRET_KEY
COMMENT = 'Secret key for Mailjet email service';

-- Grant access to the secrets to roles that will use the procedure
GRANT USAGE ON SECRET MAILJET_API_KEY TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);
GRANT USAGE ON SECRET MAILJET_SECRET_KEY TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);

-- Alternative: If you need to update existing secrets
-- ALTER SECRET MAILJET_API_KEY SET SECRET_STRING = 'your_new_mailjet_api_key_here';
-- ALTER SECRET MAILJET_SECRET_KEY SET SECRET_STRING = 'your_new_mailjet_secret_key_here';

-- 4. Grant PyPI repository access (required for packages)
-- Account administrator must grant this role
GRANT DATABASE ROLE SNOWFLAKE.PYPI_REPOSITORY_USER TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);

-- 5. Create External Access Integration for Mailjet API
CREATE OR REPLACE NETWORK RULE mailjet_network_rule
  MODE = EGRESS
  TYPE = HOST_PORT
  VALUE_LIST = ('api.mailjet.com:443');

CREATE OR REPLACE EXTERNAL ACCESS INTEGRATION MAILJET_ACCESS_INTEGRATION
  ALLOWED_NETWORK_RULES = (mailjet_network_rule)
  ALLOWED_AUTHENTICATION_SECRETS = (MAILJET_API_KEY, MAILJET_SECRET_KEY)
  ENABLED = true
  COMMENT = 'External access integration for Mailjet email API';

-- Grant usage on the integration
GRANT USAGE ON INTEGRATION MAILJET_ACCESS_INTEGRATION TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);

-- 6. Create the stored procedure
-- Note: The procedure includes a SECRETS clause that maps credentials to Mailjet secrets
CREATE OR REPLACE PROCEDURE MAILJET_SEND_EMAIL(
    TO_EMAIL STRING,
    FROM_EMAIL STRING,
    SUBJECT STRING,
    TO_NAME STRING DEFAULT '',
    FROM_NAME STRING DEFAULT '',
    TEXT_CONTENT STRING DEFAULT '',
    HTML_CONTENT STRING DEFAULT '',
    CC_EMAILS STRING DEFAULT '',
    BCC_EMAILS STRING DEFAULT ''
)
RETURNS STRING
LANGUAGE PYTHON
RUNTIME_VERSION = '3.11'
ARTIFACT_REPOSITORY = snowflake.snowpark.pypi_shared_repository
PACKAGES = ('snowflake-snowpark-python','mailjet-rest','snowflake-telemetry-python','opentelemetry-api')
EXTERNAL_ACCESS_INTEGRATIONS = (MAILJET_ACCESS_INTEGRATION)
SECRETS = ('mailjet_api_key' = MAILJET_API_KEY, 'mailjet_secret_key' = MAILJET_SECRET_KEY)
HANDLER = 'send_email'
COMMENT = 'Advanced email sending function using Mailjet API. Sends professional emails with support for HTML/text content, multiple recipients (CC/BCC), and comprehensive delivery tracking. Perfect for notifications, alerts, reports, and automated communications from Snowflake Intelligence agents. Provides detailed delivery status and error handling with structured JSON responses optimized for AI consumption.'
AS
$$
import json
from mailjet_rest import Client
import _snowflake
from snowflake import telemetry
from opentelemetry import trace
import re

def send_email(to_email, from_email, subject, to_name='', from_name='', text_content='', html_content='', cc_emails='', bcc_emails=''):
    """
    Sends email using Mailjet API with comprehensive error handling and tracking.
    
    Args:
        to_email (str): Primary recipient email address (required)
        from_email (str): Sender email address (required)
        subject (str): Email subject line (required)
        to_name (str): Name of primary recipient (optional)
        from_name (str): Name of sender (optional)
        text_content (str): Plain text email content (optional if html_content provided)
        html_content (str): HTML email content (optional if text_content provided)
        cc_emails (str): Comma-separated CC email addresses (optional)
        bcc_emails (str): Comma-separated BCC email addresses (optional)
    
    Returns:
        str: JSON string containing send status and details, limited to 16KB for Snowflake Intelligence
    """
    
    # Set essential span attributes for tracking
    telemetry.set_span_attribute("mailjet.email.to", to_email[:50])  # Truncate for privacy
    telemetry.set_span_attribute("mailjet.email.from", from_email[:50])
    telemetry.set_span_attribute("mailjet.email.subject", subject[:100])
    telemetry.set_span_attribute("mailjet.procedure.status", "started")
    
    try:
        # Validate required parameters
        if not to_email or not from_email or not subject:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_missing_params")
            return json.dumps({
                "error": "Missing required parameters: to_email, from_email, and subject are required",
                "status": "error",
                "help": "Ensure all required parameters are provided"
            })
        
        # Validate email format
        email_pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
        if not re.match(email_pattern, to_email):
            telemetry.set_span_attribute("mailjet.procedure.status", "error_invalid_email")
            return json.dumps({
                "error": f"Invalid email format: {to_email}",
                "status": "error"
            })
        
        if not re.match(email_pattern, from_email):
            telemetry.set_span_attribute("mailjet.procedure.status", "error_invalid_sender")
            return json.dumps({
                "error": f"Invalid sender email format: {from_email}",
                "status": "error"
            })
        
        # Validate content
        if not text_content and not html_content:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_no_content")
            return json.dumps({
                "error": "Either text_content or html_content must be provided",
                "status": "error"
            })
        
        # Initialize Mailjet Client using Snowflake Secrets
        try:
            api_key = _snowflake.get_generic_secret_string('mailjet_api_key')
            secret_key = _snowflake.get_generic_secret_string('mailjet_secret_key')
        except Exception as secret_error:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_secret_retrieval")
            return json.dumps({
                "error": f"Failed to retrieve Mailjet credentials from Snowflake Secrets: {str(secret_error)}",
                "status": "error",
                "help": "Ensure the MAILJET_API_KEY and MAILJET_SECRET_KEY secrets exist and are mapped correctly"
            })
        
        if not api_key or not secret_key:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_empty_credentials")
            return json.dumps({
                "error": "Mailjet credentials not found in Snowflake Secrets",
                "status": "error",
                "help": "Create the secrets using: CREATE SECRET MAILJET_API_KEY TYPE = GENERIC_STRING SECRET_STRING = 'your_api_key'"
            })
        
        # Initialize Mailjet client
        mailjet = Client(auth=(api_key, secret_key), version='v3.1')
        
        # Parse additional recipients
        def parse_email_list(email_string):
            if not email_string or not email_string.strip():
                return []
            emails = [email.strip() for email in email_string.split(',') if email.strip()]
            # Validate each email
            valid_emails = []
            for email in emails:
                if re.match(email_pattern, email):
                    valid_emails.append({"Email": email})
                else:
                    telemetry.set_span_attribute("mailjet.warning.invalid_cc_bcc", email)
            return valid_emails
        
        cc_list = parse_email_list(cc_emails)
        bcc_list = parse_email_list(bcc_emails)
        
        # Prepare email data
        email_data = {
            'Messages': [
                {
                    "From": {
                        "Email": from_email,
                        "Name": from_name if from_name else from_email
                    },
                    "To": [
                        {
                            "Email": to_email,
                            "Name": to_name if to_name else to_email
                        }
                    ],
                    "Subject": subject
                }
            ]
        }
        
        # Add content
        message = email_data['Messages'][0]
        if text_content:
            message["TextPart"] = text_content
        if html_content:
            message["HTMLPart"] = html_content
        
        # Add CC/BCC if provided
        if cc_list:
            message["Cc"] = cc_list
            telemetry.set_span_attribute("mailjet.email.cc_count", len(cc_list))
        
        if bcc_list:
            message["Bcc"] = bcc_list
            telemetry.set_span_attribute("mailjet.email.bcc_count", len(bcc_list))
        
        # Send email within a custom span for precise timing
        tracer = trace.get_tracer("mailjet.send.tracer")
        
        with tracer.start_as_current_span("mailjet_api_send") as send_span:
            try:
                # Essential custom span attributes
                send_span.set_attribute("email.to", to_email[:50])
                send_span.set_attribute("email.subject", subject[:100])
                send_span.set_attribute("email.has_html", bool(html_content))
                send_span.set_attribute("email.has_text", bool(text_content))
                
                # Execute the actual send
                result = mailjet.send.create(data=email_data)
                
                # Set result attributes on custom span
                send_span.set_attribute("send.status_code", result.status_code)
                send_span.set_attribute("send.success", result.status_code == 200)
                
                if result.status_code != 200:
                    send_span.set_attribute("send.error_response", str(result.json())[:200])
                    raise Exception(f"Mailjet API error: {result.status_code} - {result.json()}")
                
            except Exception as send_error:
                # Handle errors within the custom span
                send_span.set_attribute("send.success", False)
                send_span.set_attribute("send.error_type", type(send_error).__name__)
                # Re-raise the exception to be handled by the outer try-catch
                raise
        
        # Process successful response
        response_data = result.json()
        telemetry.set_span_attribute("mailjet.send.message_count", len(response_data.get('Messages', [])))
        
        # Format response for Snowflake Intelligence
        formatted_response = {
            "status": "success",
            "message_id": None,
            "to": to_email,
            "from": from_email,
            "subject": subject,
            "delivery_status": "sent",
            "timestamp": None,
            "details": {}
        }
        
        # Extract message details
        if response_data.get('Messages') and len(response_data['Messages']) > 0:
            message_info = response_data['Messages'][0]
            formatted_response["message_id"] = message_info.get('To', [{}])[0].get('MessageID')
            formatted_response["delivery_status"] = message_info.get('Status', 'sent')
            
            # Add recipient details
            if message_info.get('To'):
                formatted_response["details"]["recipients"] = len(message_info['To'])
            if cc_list:
                formatted_response["details"]["cc_count"] = len(cc_list)
            if bcc_list:
                formatted_response["details"]["bcc_count"] = len(bcc_list)
        
        # Ensure response stays within size limits
        max_size = 16384  # 16KB
        response_json = json.dumps(formatted_response, ensure_ascii=False)
        
        if len(response_json) > max_size:
            # Truncate details if response is too large
            formatted_response["details"] = {"note": "Details truncated for size limit"}
            response_json = json.dumps(formatted_response, ensure_ascii=False)
        
        # Final success tracking
        telemetry.set_span_attribute("mailjet.procedure.status", "success")
        telemetry.set_span_attribute("mailjet.response.size", len(response_json))
        
        return response_json
        
    except Exception as e:
        # Error tracking
        telemetry.set_span_attribute("mailjet.procedure.status", "error")
        telemetry.set_span_attribute("mailjet.error.type", type(e).__name__)
        
        # Return error information in a structured format
        error_response = {
            "error": str(e),
            "to": to_email,
            "from": from_email,
            "subject": subject,
            "status": "error"
        }
        return json.dumps(error_response)
$$;

-- 7a. Create Plain Text Email Function
CREATE OR REPLACE PROCEDURE MAILJET_SEND_TEXT_EMAIL(
    TO_EMAIL STRING,
    FROM_EMAIL STRING,
    SUBJECT STRING,
    TEXT_CONTENT STRING,
    TO_NAME STRING DEFAULT '',
    FROM_NAME STRING DEFAULT '',
    CC_EMAILS STRING DEFAULT '',
    BCC_EMAILS STRING DEFAULT ''
)
RETURNS STRING
LANGUAGE PYTHON
RUNTIME_VERSION = '3.11'
ARTIFACT_REPOSITORY = snowflake.snowpark.pypi_shared_repository
PACKAGES = ('snowflake-snowpark-python','mailjet-rest','snowflake-telemetry-python','opentelemetry-api')
EXTERNAL_ACCESS_INTEGRATIONS = (MAILJET_ACCESS_INTEGRATION)
SECRETS = ('mailjet_api_key' = MAILJET_API_KEY, 'mailjet_secret_key' = MAILJET_SECRET_KEY)
HANDLER = 'send_text_email'
COMMENT = 'Specialized function for sending plain text emails via Mailjet. Optimized for simple notifications, alerts, and text-only communications with enhanced accessibility support.'
AS
$$
import json
from mailjet_rest import Client
import _snowflake
from snowflake import telemetry
from opentelemetry import trace
import re

def send_text_email(to_email, from_email, subject, text_content, to_name='', from_name='', cc_emails='', bcc_emails=''):
    """
    Sends plain text email using Mailjet API with comprehensive validation and error handling.
    
    Args:
        to_email (str): Primary recipient email address (required)
        from_email (str): Sender email address (required)
        subject (str): Email subject line (required)
        text_content (str): Plain text email content (required)
        to_name (str): Name of primary recipient (optional)
        from_name (str): Name of sender (optional)
        cc_emails (str): Comma-separated CC email addresses (optional)
        bcc_emails (str): Comma-separated BCC email addresses (optional)
    
    Returns:
        str: JSON string containing send status and details
    """
    
    # Set telemetry attributes
    telemetry.set_span_attribute("mailjet.email.type", "text_only")
    telemetry.set_span_attribute("mailjet.email.to", to_email[:50])
    telemetry.set_span_attribute("mailjet.email.from", from_email[:50])
    telemetry.set_span_attribute("mailjet.email.subject", subject[:100])
    telemetry.set_span_attribute("mailjet.procedure.status", "started")
    
    try:
        # Validate required parameters
        if not to_email or not from_email or not subject or not text_content:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_missing_params")
            return json.dumps({
                "error": "Missing required parameters: to_email, from_email, subject, and text_content are required",
                "status": "error",
                "help": "This function is specialized for plain text emails - all core parameters must be provided"
            })
        
        # Validate email formats
        email_pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
        if not re.match(email_pattern, to_email):
            return json.dumps({"error": f"Invalid recipient email format: {to_email}", "status": "error"})
        
        if not re.match(email_pattern, from_email):
            return json.dumps({"error": f"Invalid sender email format: {from_email}", "status": "error"})
        
        # Initialize Mailjet Client
        try:
            api_key = _snowflake.get_generic_secret_string('mailjet_api_key')
            secret_key = _snowflake.get_generic_secret_string('mailjet_secret_key')
            mailjet = Client(auth=(api_key, secret_key), version='v3.1')
        except Exception as e:
            return json.dumps({"error": f"Failed to initialize Mailjet client: {str(e)}", "status": "error"})
        
        # Parse CC/BCC emails
        def parse_emails(email_string):
            if not email_string or not email_string.strip():
                return []
            emails = [email.strip() for email in email_string.split(',') if email.strip()]
            return [{"Email": email} for email in emails if re.match(email_pattern, email)]
        
        cc_list = parse_emails(cc_emails)
        bcc_list = parse_emails(bcc_emails)
        
        # Prepare email data for plain text
        email_data = {
            'Messages': [{
                "From": {"Email": from_email, "Name": from_name if from_name else from_email},
                "To": [{"Email": to_email, "Name": to_name if to_name else to_email}],
                "Subject": subject,
                "TextPart": text_content
            }]
        }
        
        # Add CC/BCC if provided
        message = email_data['Messages'][0]
        if cc_list:
            message["Cc"] = cc_list
            telemetry.set_span_attribute("mailjet.email.cc_count", len(cc_list))
        if bcc_list:
            message["Bcc"] = bcc_list
            telemetry.set_span_attribute("mailjet.email.bcc_count", len(bcc_list))
        
        # Send email with telemetry tracking
        tracer = trace.get_tracer("mailjet.text.tracer")
        with tracer.start_as_current_span("mailjet_text_send") as send_span:
            send_span.set_attribute("email.type", "text_only")
            send_span.set_attribute("email.content_length", len(text_content))
            
            result = mailjet.send.create(data=email_data)
            send_span.set_attribute("send.status_code", result.status_code)
            
            if result.status_code != 200:
                raise Exception(f"Mailjet API error: {result.status_code} - {result.json()}")
        
        # Format response
        response_data = result.json()
        formatted_response = {
            "status": "success",
            "message_id": None,
            "to": to_email,
            "from": from_email,
            "subject": subject,
            "content_type": "text_only",
            "delivery_status": "sent",
            "details": {"email_type": "plain_text"}
        }
        
        if response_data.get('Messages') and len(response_data['Messages']) > 0:
            message_info = response_data['Messages'][0]
            formatted_response["message_id"] = message_info.get('To', [{}])[0].get('MessageID')
            if cc_list:
                formatted_response["details"]["cc_count"] = len(cc_list)
            if bcc_list:
                formatted_response["details"]["bcc_count"] = len(bcc_list)
        
        telemetry.set_span_attribute("mailjet.procedure.status", "success")
        return json.dumps(formatted_response)
        
    except Exception as e:
        telemetry.set_span_attribute("mailjet.procedure.status", "error")
        return json.dumps({
            "error": str(e),
            "to": to_email,
            "from": from_email,
            "subject": subject,
            "content_type": "text_only",
            "status": "error"
        })
$$;

-- 7b. Create HTML Email Function
CREATE OR REPLACE PROCEDURE MAILJET_SEND_HTML_EMAIL(
    TO_EMAIL STRING,
    FROM_EMAIL STRING,
    SUBJECT STRING,
    HTML_CONTENT STRING,
    TO_NAME STRING DEFAULT '',
    FROM_NAME STRING DEFAULT '',
    TEXT_CONTENT STRING DEFAULT '',
    CC_EMAILS STRING DEFAULT '',
    BCC_EMAILS STRING DEFAULT ''
)
RETURNS STRING
LANGUAGE PYTHON
RUNTIME_VERSION = '3.11'
ARTIFACT_REPOSITORY = snowflake.snowpark.pypi_shared_repository
PACKAGES = ('snowflake-snowpark-python','mailjet-rest','snowflake-telemetry-python','opentelemetry-api')
EXTERNAL_ACCESS_INTEGRATIONS = (MAILJET_ACCESS_INTEGRATION)
SECRETS = ('mailjet_api_key' = MAILJET_API_KEY, 'mailjet_secret_key' = MAILJET_SECRET_KEY)
HANDLER = 'send_html_email'
COMMENT = 'Specialized function for sending rich HTML emails via Mailjet. Designed for newsletters, formatted reports, and professional communications requiring visual formatting.'
AS
$$
import json
from mailjet_rest import Client
import _snowflake
from snowflake import telemetry
from opentelemetry import trace
import re

def send_html_email(to_email, from_email, subject, html_content, to_name='', from_name='', text_content='', cc_emails='', bcc_emails=''):
    """
    Sends HTML email using Mailjet API with support for rich formatting and responsive design.
    
    Args:
        to_email (str): Primary recipient email address (required)
        from_email (str): Sender email address (required)
        subject (str): Email subject line (required)
        html_content (str): HTML email content (required)
        to_name (str): Name of primary recipient (optional)
        from_name (str): Name of sender (optional)
        text_content (str): Plain text fallback content (optional but recommended)
        cc_emails (str): Comma-separated CC email addresses (optional)
        bcc_emails (str): Comma-separated BCC email addresses (optional)
    
    Returns:
        str: JSON string containing send status and details
    """
    
    # Set telemetry attributes
    telemetry.set_span_attribute("mailjet.email.type", "html_rich")
    telemetry.set_span_attribute("mailjet.email.to", to_email[:50])
    telemetry.set_span_attribute("mailjet.email.from", from_email[:50])
    telemetry.set_span_attribute("mailjet.email.subject", subject[:100])
    telemetry.set_span_attribute("mailjet.email.has_fallback", bool(text_content))
    telemetry.set_span_attribute("mailjet.procedure.status", "started")
    
    try:
        # Validate required parameters
        if not to_email or not from_email or not subject or not html_content:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_missing_params")
            return json.dumps({
                "error": "Missing required parameters: to_email, from_email, subject, and html_content are required",
                "status": "error",
                "help": "This function is specialized for HTML emails - all core parameters must be provided"
            })
        
        # Validate email formats
        email_pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
        if not re.match(email_pattern, to_email):
            return json.dumps({"error": f"Invalid recipient email format: {to_email}", "status": "error"})
        
        if not re.match(email_pattern, from_email):
            return json.dumps({"error": f"Invalid sender email format: {from_email}", "status": "error"})
        
        # Initialize Mailjet Client
        try:
            api_key = _snowflake.get_generic_secret_string('mailjet_api_key')
            secret_key = _snowflake.get_generic_secret_string('mailjet_secret_key')
            mailjet = Client(auth=(api_key, secret_key), version='v3.1')
        except Exception as e:
            return json.dumps({"error": f"Failed to initialize Mailjet client: {str(e)}", "status": "error"})
        
        # Parse CC/BCC emails
        def parse_emails(email_string):
            if not email_string or not email_string.strip():
                return []
            emails = [email.strip() for email in email_string.split(',') if email.strip()]
            return [{"Email": email} for email in emails if re.match(email_pattern, email)]
        
        cc_list = parse_emails(cc_emails)
        bcc_list = parse_emails(bcc_emails)
        
        # Prepare email data for HTML
        email_data = {
            'Messages': [{
                "From": {"Email": from_email, "Name": from_name if from_name else from_email},
                "To": [{"Email": to_email, "Name": to_name if to_name else to_email}],
                "Subject": subject,
                "HTMLPart": html_content
            }]
        }
        
        # Add text fallback if provided (best practice for HTML emails)
        message = email_data['Messages'][0]
        if text_content:
            message["TextPart"] = text_content
            telemetry.set_span_attribute("mailjet.email.multipart", True)
        
        # Add CC/BCC if provided
        if cc_list:
            message["Cc"] = cc_list
            telemetry.set_span_attribute("mailjet.email.cc_count", len(cc_list))
        if bcc_list:
            message["Bcc"] = bcc_list
            telemetry.set_span_attribute("mailjet.email.bcc_count", len(bcc_list))
        
        # Send email with telemetry tracking
        tracer = trace.get_tracer("mailjet.html.tracer")
        with tracer.start_as_current_span("mailjet_html_send") as send_span:
            send_span.set_attribute("email.type", "html_rich")
            send_span.set_attribute("email.html_length", len(html_content))
            send_span.set_attribute("email.has_text_fallback", bool(text_content))
            
            result = mailjet.send.create(data=email_data)
            send_span.set_attribute("send.status_code", result.status_code)
            
            if result.status_code != 200:
                raise Exception(f"Mailjet API error: {result.status_code} - {result.json()}")
        
        # Format response
        response_data = result.json()
        formatted_response = {
            "status": "success",
            "message_id": None,
            "to": to_email,
            "from": from_email,
            "subject": subject,
            "content_type": "html_rich",
            "delivery_status": "sent",
            "details": {
                "email_type": "html",
                "has_text_fallback": bool(text_content),
                "html_size": len(html_content)
            }
        }
        
        if response_data.get('Messages') and len(response_data['Messages']) > 0:
            message_info = response_data['Messages'][0]
            formatted_response["message_id"] = message_info.get('To', [{}])[0].get('MessageID')
            if cc_list:
                formatted_response["details"]["cc_count"] = len(cc_list)
            if bcc_list:
                formatted_response["details"]["bcc_count"] = len(bcc_list)
        
        telemetry.set_span_attribute("mailjet.procedure.status", "success")
        return json.dumps(formatted_response)
        
    except Exception as e:
        telemetry.set_span_attribute("mailjet.procedure.status", "error")
        return json.dumps({
            "error": str(e),
            "to": to_email,
            "from": from_email,
            "subject": subject,
            "content_type": "html_rich",
            "status": "error"
        })
$$;

-- 7c. Create Template-Based Email Function
CREATE OR REPLACE PROCEDURE MAILJET_SEND_TEMPLATE_EMAIL(
    TO_EMAIL STRING,
    FROM_EMAIL STRING,
    TEMPLATE_ID INTEGER,
    TEMPLATE_VARIABLES OBJECT DEFAULT NULL,
    TO_NAME STRING DEFAULT '',
    FROM_NAME STRING DEFAULT '',
    SUBJECT_OVERRIDE STRING DEFAULT '',
    CC_EMAILS STRING DEFAULT '',
    BCC_EMAILS STRING DEFAULT ''
)
RETURNS STRING
LANGUAGE PYTHON
RUNTIME_VERSION = '3.11'
ARTIFACT_REPOSITORY = snowflake.snowpark.pypi_shared_repository
PACKAGES = ('snowflake-snowpark-python','mailjet-rest','snowflake-telemetry-python','opentelemetry-api')
EXTERNAL_ACCESS_INTEGRATIONS = (MAILJET_ACCESS_INTEGRATION)
SECRETS = ('mailjet_api_key' = MAILJET_API_KEY, 'mailjet_secret_key' = MAILJET_SECRET_KEY)
HANDLER = 'send_template_email'
COMMENT = 'Specialized function for sending emails using predefined Mailjet templates. Ensures consistent branding for automated campaigns and professional communications.'
AS
$$
import json
from mailjet_rest import Client
import _snowflake
from snowflake import telemetry
from opentelemetry import trace
import re

def send_template_email(to_email, from_email, template_id, template_variables=None, to_name='', from_name='', subject_override='', cc_emails='', bcc_emails=''):
    """
    Sends email using Mailjet template with variable substitution and consistent formatting.
    
    Args:
        to_email (str): Primary recipient email address (required)
        from_email (str): Sender email address (required)
        template_id (int): Mailjet template ID (required)
        template_variables (dict): Variables to populate template placeholders (optional)
        to_name (str): Name of primary recipient (optional)
        from_name (str): Name of sender (optional)
        subject_override (str): Override template subject (optional)
        cc_emails (str): Comma-separated CC email addresses (optional)
        bcc_emails (str): Comma-separated BCC email addresses (optional)
    
    Returns:
        str: JSON string containing send status and details
    """
    
    # Set telemetry attributes
    telemetry.set_span_attribute("mailjet.email.type", "template_based")
    telemetry.set_span_attribute("mailjet.email.to", to_email[:50])
    telemetry.set_span_attribute("mailjet.email.from", from_email[:50])
    telemetry.set_span_attribute("mailjet.template.id", template_id)
    telemetry.set_span_attribute("mailjet.template.has_variables", bool(template_variables))
    telemetry.set_span_attribute("mailjet.procedure.status", "started")
    
    try:
        # Validate required parameters
        if not to_email or not from_email or not template_id:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_missing_params")
            return json.dumps({
                "error": "Missing required parameters: to_email, from_email, and template_id are required",
                "status": "error",
                "help": "This function requires a valid Mailjet template ID to send emails"
            })
        
        # Validate template ID is a positive integer
        if not isinstance(template_id, int) or template_id <= 0:
            return json.dumps({
                "error": f"Invalid template_id: {template_id}. Must be a positive integer",
                "status": "error"
            })
        
        # Validate email formats
        email_pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
        if not re.match(email_pattern, to_email):
            return json.dumps({"error": f"Invalid recipient email format: {to_email}", "status": "error"})
        
        if not re.match(email_pattern, from_email):
            return json.dumps({"error": f"Invalid sender email format: {from_email}", "status": "error"})
        
        # Initialize Mailjet Client
        try:
            api_key = _snowflake.get_generic_secret_string('mailjet_api_key')
            secret_key = _snowflake.get_generic_secret_string('mailjet_secret_key')
            mailjet = Client(auth=(api_key, secret_key), version='v3.1')
        except Exception as e:
            return json.dumps({"error": f"Failed to initialize Mailjet client: {str(e)}", "status": "error"})
        
        # Parse CC/BCC emails
        def parse_emails(email_string):
            if not email_string or not email_string.strip():
                return []
            emails = [email.strip() for email in email_string.split(',') if email.strip()]
            return [{"Email": email} for email in emails if re.match(email_pattern, email)]
        
        cc_list = parse_emails(cc_emails)
        bcc_list = parse_emails(bcc_emails)
        
        # Prepare template variables
        variables = {}
        if template_variables:
            # Convert Snowflake OBJECT to Python dict if needed
            if hasattr(template_variables, 'items'):
                variables = dict(template_variables)
            elif isinstance(template_variables, dict):
                variables = template_variables
            else:
                # Try to parse as JSON string
                try:
                    variables = json.loads(str(template_variables))
                except:
                    variables = {}
        
        telemetry.set_span_attribute("mailjet.template.variable_count", len(variables))
        
        # Prepare email data for template
        email_data = {
            'Messages': [{
                "From": {"Email": from_email, "Name": from_name if from_name else from_email},
                "To": [{"Email": to_email, "Name": to_name if to_name else to_email}],
                "TemplateID": template_id,
                "TemplateLanguage": True
            }]
        }
        
        # Add template variables if provided
        message = email_data['Messages'][0]
        if variables:
            message["Variables"] = variables
        
        # Override subject if provided
        if subject_override:
            message["Subject"] = subject_override
            telemetry.set_span_attribute("mailjet.template.subject_override", True)
        
        # Add CC/BCC if provided
        if cc_list:
            message["Cc"] = cc_list
            telemetry.set_span_attribute("mailjet.email.cc_count", len(cc_list))
        if bcc_list:
            message["Bcc"] = bcc_list
            telemetry.set_span_attribute("mailjet.email.bcc_count", len(bcc_list))
        
        # Send email with telemetry tracking
        tracer = trace.get_tracer("mailjet.template.tracer")
        with tracer.start_as_current_span("mailjet_template_send") as send_span:
            send_span.set_attribute("email.type", "template_based")
            send_span.set_attribute("template.id", template_id)
            send_span.set_attribute("template.variable_count", len(variables))
            
            result = mailjet.send.create(data=email_data)
            send_span.set_attribute("send.status_code", result.status_code)
            
            if result.status_code != 200:
                raise Exception(f"Mailjet API error: {result.status_code} - {result.json()}")
        
        # Format response
        response_data = result.json()
        formatted_response = {
            "status": "success",
            "message_id": None,
            "to": to_email,
            "from": from_email,
            "template_id": template_id,
            "content_type": "template_based",
            "delivery_status": "sent",
            "details": {
                "email_type": "template",
                "template_id": template_id,
                "variables_used": len(variables),
                "subject_overridden": bool(subject_override)
            }
        }
        
        if response_data.get('Messages') and len(response_data['Messages']) > 0:
            message_info = response_data['Messages'][0]
            formatted_response["message_id"] = message_info.get('To', [{}])[0].get('MessageID')
            if cc_list:
                formatted_response["details"]["cc_count"] = len(cc_list)
            if bcc_list:
                formatted_response["details"]["bcc_count"] = len(bcc_list)
        
        telemetry.set_span_attribute("mailjet.procedure.status", "success")
        return json.dumps(formatted_response)
        
    except Exception as e:
        telemetry.set_span_attribute("mailjet.procedure.status", "error")
        return json.dumps({
            "error": str(e),
            "to": to_email,
            "from": from_email,
            "template_id": template_id,
            "content_type": "template_based",
            "status": "error"
        })
$$;

-- Grant usage on all email procedures
GRANT USAGE ON PROCEDURE SNOWFLAKE_INTELLIGENCE.TOOLS.MAILJET_SEND_EMAIL(STRING, STRING, STRING, STRING, STRING, STRING, STRING, STRING, STRING) TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);
GRANT USAGE ON PROCEDURE SNOWFLAKE_INTELLIGENCE.TOOLS.MAILJET_SEND_TEXT_EMAIL(STRING, STRING, STRING, STRING, STRING, STRING, STRING, STRING) TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);
GRANT USAGE ON PROCEDURE SNOWFLAKE_INTELLIGENCE.TOOLS.MAILJET_SEND_HTML_EMAIL(STRING, STRING, STRING, STRING, STRING, STRING, STRING, STRING, STRING) TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);
GRANT USAGE ON PROCEDURE SNOWFLAKE_INTELLIGENCE.TOOLS.MAILJET_SEND_TEMPLATE_EMAIL(STRING, STRING, INTEGER, OBJECT, STRING, STRING, STRING, STRING, STRING) TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);

-- 9. Test the procedures 
USE ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);

-- Test the original comprehensive function
CALL SNOWFLAKE_INTELLIGENCE.TOOLS.MAILJET_SEND_EMAIL(
    $TEST_TO_EMAIL,
    $TEST_FROM_EMAIL,
    'Test Email from Snowflake - Comprehensive Function',
    'Test Recipient',
    'Snowflake Intelligence',
    'This is a test email sent from Snowflake Intelligence using the comprehensive Mailjet function.',
    '<h1>Test Email</h1><p>This is a <strong>test email</strong> sent from Snowflake Intelligence using the comprehensive Mailjet function.</p>'
);

-- Test the plain text specialized function
CALL SNOWFLAKE_INTELLIGENCE.TOOLS.MAILJET_SEND_TEXT_EMAIL(
    $TEST_TO_EMAIL,
    $TEST_FROM_EMAIL,
    'Plain Text Test - Specialized Function',
    'This is a plain text test email sent using the specialized text-only function. Clean and simple formatting for optimal accessibility.',
    'Test Recipient',
    'Snowflake Text Service'
);

-- Test the HTML specialized function
CALL SNOWFLAKE_INTELLIGENCE.TOOLS.MAILJET_SEND_HTML_EMAIL(
    $TEST_TO_EMAIL,
    $TEST_FROM_EMAIL,
    'HTML Test - Specialized Function',
    '<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;"><h1 style="color: #0066cc;">HTML Email Test</h1><p>This is a <strong>rich HTML email</strong> sent using the specialized HTML function.</p><div style="background: #f0f8ff; padding: 15px; border-radius: 5px; margin: 10px 0;"><p><em>Professional HTML email formatting with responsive design.</em></p></div><p>Best regards,<br><strong>Snowflake Intelligence</strong></p></div>',
    'Test Recipient',
    'Snowflake HTML Service',
    'This is the plain text fallback for the HTML email test.'
);

-- Test the template-based function
-- Note: Replace 123456 with an actual Mailjet template ID from your account
CALL SNOWFLAKE_INTELLIGENCE.TOOLS.MAILJET_SEND_TEMPLATE_EMAIL(
    $TEST_TO_EMAIL,
    $TEST_FROM_EMAIL,
    123456,  -- Replace with your actual template ID
    OBJECT_CONSTRUCT('name', 'Test User', 'company', 'Snowflake Intelligence', 'message', 'Template test successful!'),
    'Test Recipient',
    'Snowflake Template Service',
    'Template Test - Overridden Subject'
);
