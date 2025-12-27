# Django + UV Project Generator Kit

A comprehensive toolkit for scaffolding Django projects with your standard workflow patterns.

## Contents

| File | Description |
|------|-------------|
| `django-uv-generator.sh` | Main project generator script |
| `create-app.sh` | App generator for adding new apps to existing projects |
| `docker-compose.template.yml` | Docker Compose template for full stack deployment |
| `Dockerfile.template` | Production-ready Dockerfile |

## Quick Start

```bash
# Make executable
chmod +x django-uv-generator.sh

# Create a basic project
./django-uv-generator.sh my_project

# Create a full-featured project
./django-uv-generator.sh verification_portal --full

# Create with specific features
./django-uv-generator.sh api_backend --celery --drf
```

## Generator Options

| Option | Description |
|--------|-------------|
| `--celery` | Includes Celery, Redis, Celery Beat, and Celery Results |
| `--drf` | Includes Django REST Framework, JWT auth, and DRF Spectacular |
| `--mysql` | Uses MySQL instead of SQLite |
| `--full` | Includes all options above |

## What Gets Generated

### Always Included
- **Django Unfold** - Modern admin theme with your color scheme
- **MinIO Storage** - S3-compatible storage (toggleable via env)
- **Django Simple History** - Audit trails on all models
- **Django Mirage Fields** - Field-level encryption
- **Custom User Model** - Email-based auth with UUID, CustomUserManager
- **CORS Headers** - Pre-configured for frontend development
- **WhiteNoise** - Static file serving with compressed manifest
- **Gunicorn** - Production WSGI server
- **Logging** - Console + file logging configured
- **Start scripts** - Development and production ready

### With --celery
- Celery worker configuration
- Redis as message broker
- Celery Beat for scheduled tasks
- Django Celery Results for storing task results

### With --drf
- Django REST Framework
- JWT Authentication (SimpleJWT)
- DRF Spectacular for OpenAPI docs (Swagger UI + ReDoc)
- Token endpoints pre-configured (`/api/token/`, `/api/token/refresh/`, `/api/token/verify/`)
- Auth endpoints (`/api/auth/signup/`, `/api/auth/me/`, `/api/auth/me/update/`)
- User serializers and forms included

### With --mysql
- MySQL database configuration
- mysqlclient driver

## Project Structure

```
my_project/
├── core/
│   ├── __init__.py      # Celery app import
│   ├── settings.py      # Configured settings
│   ├── urls.py          # URL configuration
│   ├── wsgi.py
│   └── celery.py        # Celery configuration (if --celery)
├── users/
│   ├── models.py        # Custom User model
│   ├── admin.py         # Unfold admin setup
│   └── urls.py          # Auth endpoints (if --drf)
├── static/
│   ├── css/style.css
│   └── js/script.js
├── templates/
├── media/
├── logs/
├── .env
├── .env.example
├── .gitignore
├── pyproject.toml
├── start.sh             # Development startup
├── start-prod.sh        # Production startup
└── README.md
```

## Adding New Apps

After project creation, use the app generator:

```bash
# Copy to your project
cp create-app.sh my_project/

# Generate a new app
cd my_project
./create-app.sh documents
```

This creates:
- UUID-based models with history
- Unfold-styled admin
- DRF serializers/viewsets (if DRF installed)
- Celery tasks skeleton (if Celery installed)
- Basic tests

## Docker Deployment

1. Copy templates to your project:
```bash
cp docker-compose.template.yml my_project/docker-compose.yml
cp Dockerfile.template my_project/Dockerfile
```

2. Build and run:
```bash
cd my_project
docker-compose up -d
```

## Environment Variables

Key variables in `.env`:

```bash
# Core
DEBUG=True
SECRET_KEY=change-me
ALLOWED_HOSTS=localhost,127.0.0.1

# Database (MySQL)
DB_NAME=django_db
DB_USER=root
DB_PASSWORD=password
DB_HOST=localhost
DB_PORT=3306

# MinIO
USE_MINIO=False
MINIO_ENDPOINT=localhost:9000
MINIO_ACCESS_KEY=minio
MINIO_SECRET_KEY=minio123

# Celery
CELERY_BROKER_URL=redis://localhost:6379/0
```

## Common Commands

```bash
# Development
uv run python manage.py runserver
uv run python manage.py makemigrations
uv run python manage.py migrate
uv run python manage.py createsuperuser

# Celery
uv run celery -A core worker --loglevel=info
uv run celery -A core beat --loglevel=info

# Production
uv run gunicorn core.wsgi:application --bind 0.0.0.0:8000 --workers 4

# Testing
uv run python manage.py test
```

## Customization Tips

### Changing the Admin Theme Colors

Edit `UNFOLD["COLORS"]` in `settings.py`. The generator uses your gold/amber primary palette.

### Adding New Model Patterns

Use the BaseModel from the users app as a template:

```python
from django.db import models
from simple_history.models import HistoricalRecords
import uuid

class MyModel(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    history = HistoricalRecords()
```

### User Model Features

The generated User model uses email as the primary identifier:

```python
# Login with email instead of username
USERNAME_FIELD = "email"
EMAIL_FIELD = "email"
REQUIRED_FIELDS = []

# CustomUserManager handles user creation
User.objects.create_user(email="user@example.com", password="secret")
User.objects.create_superuser(email="admin@example.com", password="secret")
```

Fields included: `email`, `first_name`, `last_name`, `username`, `phone_number`, `profile_picture`, `is_verified`

### Encrypted Fields

Use mirage fields for sensitive data:

```python
from mirage import fields

class SensitiveModel(models.Model):
    id_number = fields.EncryptedCharField(max_length=100)
    account_number = fields.EncryptedCharField(max_length=100)
```

## Version Compatibility

- Python: 3.13+
- Django: 5.1+
- UV: Latest

---

## Recommended RBAC Packages

If you need role-based access control beyond Django's built-in permissions:

| Package | Use Case | Install |
|---------|----------|---------|
| `django-guardian` | Object-level permissions | `uv add django-guardian` |
| `django-role-permissions` | Simple role-based access | `uv add django-role-permissions` |
| `django-rules` | Predicate-based rules | `uv add rules` |
| `drf-access-policy` | DRF view policies | `uv add drf-access-policy` |

---

Generated with ❤️ for consistent Django workflows
