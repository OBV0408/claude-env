# Audit output schema (write ONE JSON file with this top-level shape)

{
  "agent": "<your agent name>",
  "queries_run": ["gmail query strings you used"],
  "emails": [ {
      "email_id": "Gmail message id", "thread_id": "...", "sender": "addr", "sender_name": "...",
      "subject": "...", "received_date": "ISO8601", "summary": "1 sentence, no secrets",
      "category": "EDUCATION|PERSONAL|PROFESSIONAL|FINANCIAL|INFORMATIONAL|SECURITY",
      "subcategory": "e.g. Admissions, Financial Aid, Recruiting, Bills, Account Notifications",
      "priority": 1-5 (1 Critical,2 High,3 Medium,4 Low,5 Unnecessary),
      "urgency": "immediate|soon|later|none",
      "action_required": true/false,
      "action_status": "requires_response|requires_decision|requires_external_action|waiting_on_other|informational|completed|requires_followup",
      "deadline": "YYYY-MM-DD or null",
      "attachments": ["filenames"], "proposed_labels": ["EDUCATION/Admissions"],
      "confidence": 0.0-1.0, "reason": "why this classification", "view_url": "..."
  } ],
  "tasks": [ {"description": "...", "source_email_id": "...", "thread_id": "...", "responsible": "user|<name>",
              "due_date": "YYYY-MM-DD or null", "priority": 1-5, "status": "open|waiting|done|unknown", "confidence": 0-1} ],
  "deadlines": [ {"date": "YYYY-MM-DD", "description": "...", "source_email_id": "...", "certainty": "explicit|inferred"} ],
  "contacts": [ {"name": "...", "email_address": "...", "organization": "...", "relationship_category": "...",
                 "important_topics": ["..."], "last_contact": "YYYY-MM-DD", "message_count_est": n, "notes": "..."} ],
  "conversations": [ {"thread_id": "...", "participants": ["..."], "subject": "...", "summary": "...",
                      "latest_message_date": "...", "current_status": "awaiting_user|awaiting_other|resolved|unclear",
                      "unresolved_questions": ["..."]} ],
  "subscriptions": [ {"sender": "addr", "name": "...", "type": "newsletter|promotion|notification|admissions_marketing",
                      "est_frequency": "daily|weekly|...", "count_seen": n, "last_received": "YYYY-MM-DD",
                      "relevance": "high|medium|low|none", "recommendation": "keep|filter_to_label|unsubscribe_candidate"} ],
  "security_flags": [ {"email_id": "...", "issue": "...", "severity": "high|medium|low", "recommended_action": "..."} ],
  "findings": ["short bullet observations about organization problems / overlooked items"]
}

Rules: Only include emails worth recording (skip routine promos individually — aggregate them in subscriptions).
Every deadline must cite a source_email_id. Never include passwords, verification codes, full account numbers.
