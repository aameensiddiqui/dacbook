# Database Schema

All services enforce **Database-per-Service** isolation using a single MySQL 8.4 instance with three distinct schemas and three least-privilege accounts (`core_user`, `admin_user`, `pay_user`).

---

## 1. Core Database (`dacbook_core`)

```mermaid
erDiagram
    USERS ||--o{ REFRESH_TOKENS : "has"
    USERS ||--|| PROFILES : "owns"
    USERS ||--o{ VERIFICATION_REQUESTS : "submits"
    USERS ||--o{ POSTS : "authors"
    POSTS ||--o{ COMMENTS : "has"
    USERS ||--o{ REFERRAL_POSTS : "offers"
    REFERRAL_POSTS ||--o{ REFERRAL_REQUESTS : "receives"
    USERS ||--o{ REFERRAL_REQUESTS : "applies"
    USERS ||--o{ MENTORSHIP_SESSIONS : "books_or_mentors"
    CONVERSATIONS ||--o{ CONVERSATION_MEMBERS : "includes"
    CONVERSATIONS ||--o{ MESSAGES : "contains"
    USERS ||--o{ REPORTS : "files"

    USERS {
        bigint id PK
        varchar prn UK
        varchar email UK
        varchar password_hash
        varchar full_name
        enum role "MEMBER|VERIFIED|ADMIN"
        enum claimed_type "STUDENT|ALUMNI"
        enum status "ACTIVE|BANNED"
        timestamp created_at
    }

    PROFILES {
        bigint user_id PK,FK
        varchar centre
        varchar course
        int batch_year
        tinyint batch_month "2=Feb, 8=Aug"
        varchar current_company
        varchar job_title
        decimal tenth_pct "Private eligibility field"
        decimal twelfth_pct "Private eligibility field"
        decimal grad_pct "Private eligibility field"
        json social_links
        boolean open_to_refer
        boolean open_to_mentor
        int mentor_price_inr
        boolean is_searchable
        text bio
    }

    VERIFICATION_REQUESTS {
        bigint id PK
        bigint user_id FK
        enum claimed_type "STUDENT|ALUMNI"
        varchar proof_object_key
        enum status "PENDING|APPROVED|REJECTED"
        varchar reviewer_note
        timestamp created_at
        timestamp decided_at
    }

    POSTS {
        bigint id PK
        bigint author_id FK
        enum type "INTERVIEW_EXPERIENCE|RESOURCE|DISCUSSION|QUESTION"
        varchar title
        text body_md
        varchar company
        varchar role_applied
        int rounds
        tinyint difficulty "1 to 5"
        enum outcome "SELECTED|REJECTED|WAITING"
        enum status "ACTIVE|REMOVED"
        timestamp created_at
    }

    COMMENTS {
        bigint id PK
        bigint post_id FK
        bigint author_id FK
        text body
        enum status "ACTIVE|REMOVED"
        timestamp created_at
    }

    REFERRAL_POSTS {
        bigint id PK
        bigint alumni_id FK
        varchar company
        varchar job_role
        decimal min_tenth_pct
        decimal min_twelfth_pct
        decimal min_grad_pct
        json target_courses
        int max_slots
        int used_slots
        enum status "OPEN|CLOSED|EXPIRED"
        timestamp expires_at
    }

    REFERRAL_REQUESTS {
        bigint id PK
        bigint referral_id FK
        bigint student_id FK
        varchar resume_url
        varchar pitch_note
        enum status "PENDING|ACCEPTED|DECLINED"
        timestamp created_at
    }

    MENTORSHIP_SESSIONS {
        bigint id PK
        bigint mentor_id FK
        bigint mentee_id FK
        varchar topic
        int amount_paise
        varchar payment_ref
        enum status "AWAITING_PAYMENT|CONFIRMED|EXPIRED|COMPLETED|REFUND_REQUIRED"
        timestamp expires_at
    }

    CONVERSATIONS {
        bigint id PK
        enum type "DIRECT|GROUP"
        varchar channel_key UK "dm:min:max or cohort:CENTRE-COURSE-YYYY-MM"
        varchar title
        timestamp created_at
    }

    CONVERSATION_MEMBERS {
        bigint conversation_id PK,FK
        bigint user_id PK,FK
        bigint last_read_message_id
    }

    MESSAGES {
        bigint id PK
        bigint conversation_id FK
        bigint sender_id FK
        text body
        timestamp created_at
    }
```

Supporting infrastructure tables in `dacbook_core`: `refresh_tokens`, `blocks`, `outbox_messages`, `processed_events`.

---

## 2. Admin (`dacbook_admin`) and Payment (`dacbook_payments`) Databases

```mermaid
erDiagram
    VERIFICATION_CASES ||--o{ AUDIT_LOGS : "recorded_in"
    MODERATION_CASES ||--o{ AUDIT_LOGS : "recorded_in"
    PAYMENT_ORDERS ||--o{ PAYMENT_TRANSACTIONS : "settled_by"

    VERIFICATION_CASES {
        int id PK
        bigint request_id UK
        bigint user_id
        varchar prn
        varchar full_name
        varchar claimed_type
        varchar centre
        varchar course
        int batch_year
        tinyint batch_month
        varchar proof_object_key
        enum status "Pending|Approved|Rejected"
        bigint reviewed_by_admin_id
        varchar reviewer_note
        datetime decided_at
    }

    MODERATION_CASES {
        int id PK
        varchar target_type
        bigint target_id
        int report_count
        json target_snapshot
        enum status "Open|Dismissed|Removed|Banned"
        bigint resolved_by_admin_id
    }

    AUDIT_LOGS {
        int id PK
        bigint admin_id
        varchar action
        varchar target_type
        varchar target_id
        varchar details
        datetime timestamp
    }

    PAYMENT_ORDERS {
        bigint id PK
        bigint session_id UK
        bigint mentee_id
        int amount_paise
        varchar razorpay_order_id UK
        enum status "CREATED|PAID|FAILED|EXPIRED"
        datetime created_at
    }

    PAYMENT_TRANSACTIONS {
        bigint id PK
        bigint order_id FK
        varchar razorpay_payment_id UK
        boolean signature_verified
        datetime processed_at
    }
```

Supporting infrastructure tables in `dacbook_admin` and `dacbook_payments`: `outbox_messages`, `processed_events`.
