#!/bin/bash

# ============================================================================
# Django Project Generator with UV
# Author: Graham's Workflow Automation
# Description: Creates a Django project with common patterns and configurations
# ============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Default values
PROJECT_NAME=""
INCLUDE_CELERY=false
INCLUDE_DRF=false
INCLUDE_MYSQL=false
DB_TYPE="sqlite"

# Print banner
print_banner() {
    echo -e "${CYAN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║           Django + UV Project Generator                      ║"
    echo "║                  Workflow Automation                         ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# Print usage
usage() {
    echo -e "${YELLOW}Usage:${NC} $0 <project_name> [options]"
    echo ""
    echo -e "${YELLOW}Options:${NC}"
    echo "  --celery      Include Celery, Redis, and Celery Beat"
    echo "  --drf         Include Django REST Framework with JWT & Spectacular"
    echo "  --mysql       Use MySQL instead of SQLite"
    echo "  --full        Include all options (celery, drf, mysql)"
    echo "  --help        Show this help message"
    echo ""
    echo -e "${YELLOW}Example:${NC}"
    echo "  $0 my_project --celery --drf"
    echo "  $0 verification_portal --full"
    exit 1
}

# Parse arguments
parse_args() {
    if [ $# -lt 1 ]; then
        usage
    fi

    PROJECT_NAME=$1
    shift

    while [[ $# -gt 0 ]]; do
        case $1 in
            --celery)
                INCLUDE_CELERY=true
                shift
                ;;
            --drf)
                INCLUDE_DRF=true
                shift
                ;;
            --mysql)
                INCLUDE_MYSQL=true
                DB_TYPE="mysql"
                shift
                ;;
            --full)
                INCLUDE_CELERY=true
                INCLUDE_DRF=true
                INCLUDE_MYSQL=true
                DB_TYPE="mysql"
                shift
                ;;
            --help)
                usage
                ;;
            *)
                echo -e "${RED}Unknown option: $1${NC}"
                usage
                ;;
        esac
    done
}

# Check prerequisites
check_prerequisites() {
    echo -e "${BLUE}[1/8] Checking prerequisites...${NC}"
    
    if ! command -v uv &> /dev/null; then
        echo -e "${RED}Error: UV is not installed. Install it with:${NC}"
        echo "curl -LsSf https://astral.sh/uv/install.sh | sh"
        exit 1
    fi
    
    echo -e "${GREEN}✓ UV found: $(uv --version)${NC}"
}

# Initialize project with UV
init_project() {
    echo -e "${BLUE}[2/8] Initializing project with UV...${NC}"
    
    mkdir -p "$PROJECT_NAME"
    cd "$PROJECT_NAME"
    
    uv init --no-readme
    
    echo -e "${GREEN}✓ UV project initialized${NC}"
}

# Build dependencies list
build_dependencies() {
    echo -e "${BLUE}[3/8] Adding dependencies...${NC}"
    
    # Core dependencies (always included)
    DEPS=(
        "django>=5.1"
        "django-unfold>=0.74.0"
        "django-minio-storage>=0.5.9"
        "django-simple-history>=3.11.0"
        "django-mirage-field>=1.4.0"
        "django-extensions>=4.1"
        "django-cors-headers>=4.9.0"
        "python-dotenv>=1.2.1"
        "pillow>=12.0.0"
        "gunicorn>=23.0.0"
        "whitenoise>=6.11.0"
        "requests>=2.32.5"
    )
    
    # Celery dependencies
    if [ "$INCLUDE_CELERY" = true ]; then
        DEPS+=(
            "celery>=5.6.0"
            "django-celery-beat>=2.1.0"
            "django-celery-results>=2.6.0"
            "redis>=7.1.0"
        )
    fi
    
    # DRF dependencies
    if [ "$INCLUDE_DRF" = true ]; then
        DEPS+=(
            "djangorestframework>=3.16.1"
            "djangorestframework-simplejwt>=5.5.1"
            "drf-spectacular>=0.29.0"
        )
    fi
    
    # MySQL dependencies
    if [ "$INCLUDE_MYSQL" = true ]; then
        DEPS+=("mysqlclient>=2.2.7")
    fi
    
    # Add all dependencies
    for dep in "${DEPS[@]}"; do
        uv add "$dep"
    done
    
    echo -e "${GREEN}✓ Dependencies added${NC}"
}

# Create Django project structure
create_django_project() {
    echo -e "${BLUE}[4/8] Creating Django project structure...${NC}"
    
    uv run django-admin startproject core .
    uv run python manage.py startapp users
    
    # Create additional directories
    mkdir -p static/css static/js templates media logs
    
    # Create .gitkeep for logs directory
    touch logs/.gitkeep
    
    echo -e "${GREEN}✓ Django project created${NC}"
}

# Create settings file
create_settings() {
    echo -e "${BLUE}[5/8] Configuring settings...${NC}"
    
    cat > core/settings.py << 'SETTINGS_EOF'
from pathlib import Path
from django.templatetags.static import static
import os
import mimetypes
from dotenv import load_dotenv

load_dotenv()

# Build paths inside the project like this: BASE_DIR / 'subdir'.
BASE_DIR = Path(__file__).resolve().parent.parent

# Fix mimetypes for JavaScript files
mimetypes.add_type("text/javascript", ".js", True)

# WhiteNoise configuration
WHITENOISE_USE_FINDERS = True

# SECURITY WARNING: keep the secret key used in production secret!
SECRET_KEY = os.getenv("SECRET_KEY", "django-insecure-change-me-in-production")

# SECURITY WARNING: don't run with debug turned on in production!
DEBUG = os.getenv("DEBUG", "False").lower() == "true"

ALLOWED_HOSTS = os.getenv("ALLOWED_HOSTS", "localhost,127.0.0.1").split(",")

# Unfold Admin Configuration
UNFOLD = {
    "SITE_TITLE": os.getenv("SITE_TITLE", "Admin Portal"),
    "SITE_HEADER": os.getenv("SITE_HEADER", "Admin"),
    "SITE_URL": "/",
    "SITE_SYMBOL": "speed",
    "SHOW_HISTORY": True,
    "SHOW_VIEW_ON_SITE": True,
    "SHOW_BACK_BUTTON": False,
    "ENVIRONMENT": os.getenv("ENVIRONMENT", "Development"),
    "ENVIRONMENT_TITLE_PREFIX": os.getenv("ENVIRONMENT", "DEV"),
    "STYLES": [
        lambda request: static("css/style.css"),
    ],
    "SCRIPTS": [
        lambda request: static("js/script.js"),
    ],
    "BORDER_RADIUS": "6px",
    "COLORS": {
        "base": {
            "50": "oklch(98.5% .002 247.839)",
            "100": "oklch(96.7% .003 264.542)",
            "200": "oklch(92.8% .006 264.531)",
            "300": "oklch(87.2% .01 258.338)",
            "400": "oklch(70.7% .022 261.325)",
            "500": "oklch(55.1% .027 264.364)",
            "600": "oklch(44.6% .03 256.802)",
            "700": "oklch(37.3% .034 259.733)",
            "800": "oklch(27.8% .033 256.848)",
            "900": "oklch(21% .034 264.665)",
            "950": "oklch(13% .028 261.692)",
        },
        "primary": {
            "50": "oklch(97.8% .015 85)",
            "100": "oklch(95.2% .035 85)",
            "200": "oklch(91.5% .065 85)",
            "300": "oklch(84.8% .115 85)",
            "400": "oklch(74.2% .185 85)",
            "500": "oklch(65.8% .240 85)",
            "600": "oklch(58.5% .260 85)",
            "700": "oklch(52.3% .235 85)",
            "800": "oklch(46.8% .200 85)",
            "900": "oklch(41.2% .165 85)",
            "950": "oklch(32.5% .140 85)",
        },
        "font": {
            "subtle-light": "var(--color-base-500)",
            "subtle-dark": "var(--color-base-400)",
            "default-light": "var(--color-base-600)",
            "default-dark": "var(--color-base-300)",
            "important-light": "var(--color-base-900)",
            "important-dark": "var(--color-base-100)",
        },
    },
}

# MinIO Storage Configuration
MINIO_STORAGE_ENDPOINT = os.getenv("MINIO_ENDPOINT", "localhost:9000")
MINIO_STORAGE_ACCESS_KEY = os.getenv("MINIO_ACCESS_KEY", "minio")
MINIO_STORAGE_SECRET_KEY = os.getenv("MINIO_SECRET_KEY", "minio123")
MINIO_STORAGE_USE_HTTPS = os.getenv("MINIO_USE_HTTPS", "False").lower() == "true"
MINIO_STORAGE_REGION = os.getenv("MINIO_REGION", "us-east-1")
MINIO_STORAGE_AUTO_CREATE_MEDIA_BUCKET = os.getenv("MINIO_AUTO_CREATE_MEDIA_BUCKET", "True").lower() == "true"
MINIO_STORAGE_AUTO_CREATE_STATIC_BUCKET = os.getenv("MINIO_AUTO_CREATE_STATIC_BUCKET", "True").lower() == "true"
MINIO_STORAGE_MEDIA_BUCKET_NAME = os.getenv("MINIO_MEDIA_BUCKET_NAME", "media-bucket")
MINIO_STORAGE_STATIC_BUCKET_NAME = os.getenv("MINIO_STATIC_BUCKET_NAME", "static-bucket")

# Storage backends - Toggle between local and MinIO
USE_MINIO = os.getenv("USE_MINIO", "False").lower() == "true"

if USE_MINIO:
    STORAGES = {
        "default": {
            "BACKEND": "minio_storage.storage.MinioMediaStorage",
        },
        "staticfiles": {
            "BACKEND": "minio_storage.storage.MinioStaticStorage",
        },
    }
else:
    STORAGES = {
        "default": {
            "BACKEND": "django.core.files.storage.FileSystemStorage",
        },
        "staticfiles": {
            "BACKEND": "django.contrib.staticfiles.storage.StaticFilesStorage",
        },
    }

SETTINGS_EOF

    # Add installed apps based on options
    cat >> core/settings.py << APPS_EOF

# Application definition
INSTALLED_APPS = [
    "unfold",
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
    # Third-party apps
    "django_extensions",
    "corsheaders",
    "minio_storage",
    "simple_history",
APPS_EOF

    if [ "$INCLUDE_CELERY" = true ]; then
        cat >> core/settings.py << 'CELERY_APPS_EOF'
    "django_celery_beat",
    "django_celery_results",
CELERY_APPS_EOF
    fi

    if [ "$INCLUDE_DRF" = true ]; then
        cat >> core/settings.py << 'DRF_APPS_EOF'
    "rest_framework",
    "rest_framework_simplejwt",
    "drf_spectacular",
DRF_APPS_EOF
    fi

    cat >> core/settings.py << 'LOCAL_APPS_EOF'
    # Local apps
    "users",
]

LOCAL_APPS_EOF

    # Add middleware
    cat >> core/settings.py << 'MIDDLEWARE_EOF'
MIDDLEWARE = [
    "django.middleware.security.SecurityMiddleware",
    "whitenoise.middleware.WhiteNoiseMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "corsheaders.middleware.CorsMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
    "simple_history.middleware.HistoryRequestMiddleware",
]

ROOT_URLCONF = "core.urls"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [BASE_DIR / "templates"],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]

WSGI_APPLICATION = "core.wsgi.application"

MIDDLEWARE_EOF

    # Add database configuration
    if [ "$INCLUDE_MYSQL" = true ]; then
        cat >> core/settings.py << 'MYSQL_DB_EOF'
# Database
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.mysql",
        "NAME": os.getenv("DB_NAME", "django_db"),
        "USER": os.getenv("DB_USER", "root"),
        "PASSWORD": os.getenv("DB_PASSWORD", ""),
        "HOST": os.getenv("DB_HOST", "localhost"),
        "PORT": os.getenv("DB_PORT", "3306"),
        "OPTIONS": {
            "charset": "utf8mb4",
            "init_command": "SET sql_mode='STRICT_TRANS_TABLES'",
        },
    }
}

MYSQL_DB_EOF
    else
        cat >> core/settings.py << 'SQLITE_DB_EOF'
# Database
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.sqlite3",
        "NAME": BASE_DIR / "db.sqlite3",
    }
}

SQLITE_DB_EOF
    fi

    # Add rest of settings
    cat >> core/settings.py << 'REST_SETTINGS_EOF'
# Password validation
AUTH_PASSWORD_VALIDATORS = [
    {"NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator"},
    {"NAME": "django.contrib.auth.password_validation.MinimumLengthValidator"},
    {"NAME": "django.contrib.auth.password_validation.CommonPasswordValidator"},
    {"NAME": "django.contrib.auth.password_validation.NumericPasswordValidator"},
]

# Internationalization
LANGUAGE_CODE = "en-us"
TIME_ZONE = "Africa/Johannesburg"
USE_I18N = True
USE_TZ = True

# Static files
STATIC_URL = "static/"
STATIC_ROOT = BASE_DIR / "staticfiles"
STATICFILES_DIRS = [BASE_DIR / "static"]
STATICFILES_STORAGE = "whitenoise.storage.CompressedManifestStaticFilesStorage"

# Media files
MEDIA_URL = "media/"
MEDIA_ROOT = BASE_DIR / "media"

# Default primary key field type
DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

# Logging Configuration
LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "formatters": {
        "verbose": {
            "format": "{levelname} {asctime} {module} {process:d} {thread:d} {message}",
            "style": "{",
        },
        "simple": {
            "format": "{levelname} {message}",
            "style": "{",
        },
    },
    "handlers": {
        "console": {
            "class": "logging.StreamHandler",
            "formatter": "simple",
        },
        "file": {
            "class": "logging.FileHandler",
            "filename": BASE_DIR / "logs" / "django.log",
            "formatter": "verbose",
        },
    },
    "root": {
        "handlers": ["console"],
        "level": "INFO",
    },
    "loggers": {
        "django": {
            "handlers": ["console", "file"],
            "level": os.getenv("DJANGO_LOG_LEVEL", "INFO"),
            "propagate": False,
        },
    },
}

# CORS Configuration
CORS_ALLOWED_ORIGINS = os.getenv(
    "CORS_ALLOWED_ORIGINS", 
    "http://localhost:3000,http://127.0.0.1:3000"
).split(",")
CORS_ALLOW_CREDENTIALS = True
CORS_ALLOW_ALL_ORIGINS = os.getenv("CORS_ALLOW_ALL_ORIGINS", "False").lower() == "true"

# CSRF Trusted Origins
CSRF_TRUSTED_ORIGINS = os.getenv(
    "CSRF_TRUSTED_ORIGINS",
    "http://localhost:8000,http://127.0.0.1:8000"
).split(",")

# Security settings for production
if not DEBUG:
    SECURE_BROWSER_XSS_FILTER = True
    SECURE_CONTENT_TYPE_NOSNIFF = True
    X_FRAME_OPTIONS = "DENY"
    SECURE_HSTS_SECONDS = 31536000
    SECURE_HSTS_INCLUDE_SUBDOMAINS = True
    SECURE_HSTS_PRELOAD = True
    SESSION_COOKIE_SECURE = True
    CSRF_COOKIE_SECURE = True

REST_SETTINGS_EOF

    # Add Celery configuration if enabled
    if [ "$INCLUDE_CELERY" = true ]; then
        cat >> core/settings.py << 'CELERY_SETTINGS_EOF'

# Celery Configuration
CELERY_BROKER_URL = os.getenv("CELERY_BROKER_URL", "redis://localhost:6379/0")
CELERY_RESULT_BACKEND = "django-db"
CELERY_CACHE_BACKEND = "django-cache"
CELERY_ACCEPT_CONTENT = ["json"]
CELERY_TASK_SERIALIZER = "json"
CELERY_RESULT_SERIALIZER = "json"
CELERY_TIMEZONE = TIME_ZONE
CELERY_TASK_TRACK_STARTED = True
CELERY_TASK_TIME_LIMIT = 30 * 60
CELERY_BEAT_SCHEDULER = "django_celery_beat.schedulers:DatabaseScheduler"

CELERY_SETTINGS_EOF
    fi

    # Add DRF configuration if enabled
    if [ "$INCLUDE_DRF" = true ]; then
        cat >> core/settings.py << 'DRF_SETTINGS_EOF'

# Django REST Framework Configuration
REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": [
        "rest_framework_simplejwt.authentication.JWTAuthentication",
        "rest_framework.authentication.SessionAuthentication",
    ],
    "DEFAULT_PERMISSION_CLASSES": [
        "rest_framework.permissions.IsAuthenticated",
    ],
    "DEFAULT_SCHEMA_CLASS": "drf_spectacular.openapi.AutoSchema",
    "DEFAULT_PAGINATION_CLASS": "rest_framework.pagination.PageNumberPagination",
    "PAGE_SIZE": 20,
    "DEFAULT_THROTTLE_CLASSES": [
        "rest_framework.throttling.AnonRateThrottle",
        "rest_framework.throttling.UserRateThrottle",
    ],
    "DEFAULT_THROTTLE_RATES": {
        "anon": "100/hour",
        "user": "1000/hour",
    },
}

# Simple JWT Configuration
from datetime import timedelta
SIMPLE_JWT = {
    "ACCESS_TOKEN_LIFETIME": timedelta(minutes=60),
    "REFRESH_TOKEN_LIFETIME": timedelta(days=7),
    "ROTATE_REFRESH_TOKENS": True,
    "BLACKLIST_AFTER_ROTATION": True,
    "AUTH_HEADER_TYPES": ("Bearer",),
}

# DRF Spectacular Configuration
SPECTACULAR_SETTINGS = {
    "TITLE": os.getenv("API_TITLE", "API Documentation"),
    "DESCRIPTION": os.getenv("API_DESCRIPTION", "API Documentation"),
    "VERSION": "1.0.0",
    "SERVE_INCLUDE_SCHEMA": False,
    "COMPONENT_SPLIT_REQUEST": True,
}

DRF_SETTINGS_EOF
    fi

    echo -e "${GREEN}✓ Settings configured${NC}"
}

# Create URL configuration
create_urls() {
    echo -e "${BLUE}[6/8] Creating URL configuration...${NC}"
    
    if [ "$INCLUDE_DRF" = true ]; then
        cat > core/urls.py << 'URLS_DRF_EOF'
from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static
from drf_spectacular.views import SpectacularAPIView, SpectacularSwaggerView, SpectacularRedocView

urlpatterns = [
    path("admin/", admin.site.urls),
    # API URLs
    path("api/", include("users.urls")),
    # API Documentation
    path("api/schema/", SpectacularAPIView.as_view(), name="schema"),
    path("api/docs/", SpectacularSwaggerView.as_view(url_name="schema"), name="swagger-ui"),
    path("api/redoc/", SpectacularRedocView.as_view(url_name="schema"), name="redoc"),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
    urlpatterns += static(settings.STATIC_URL, document_root=settings.STATIC_ROOT)
URLS_DRF_EOF
    else
        cat > core/urls.py << 'URLS_SIMPLE_EOF'
from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static

urlpatterns = [
    path("admin/", admin.site.urls),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
    urlpatterns += static(settings.STATIC_URL, document_root=settings.STATIC_ROOT)
URLS_SIMPLE_EOF
    fi

    echo -e "${GREEN}✓ URLs configured${NC}"
}

# Create Celery configuration if enabled
create_celery_config() {
    if [ "$INCLUDE_CELERY" = true ]; then
        echo -e "${BLUE}[6.5/8] Creating Celery configuration...${NC}"
        
        cat > core/celery.py << 'CELERY_EOF'
import os
from celery import Celery

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "core.settings")

app = Celery("core")
app.config_from_object("django.conf:settings", namespace="CELERY")
app.autodiscover_tasks()


@app.task(bind=True, ignore_result=True)
def debug_task(self):
    print(f"Request: {self.request!r}")
CELERY_EOF

        # Update __init__.py
        cat > core/__init__.py << 'INIT_EOF'
from .celery import app as celery_app

__all__ = ("celery_app",)
INIT_EOF

        echo -e "${GREEN}✓ Celery configured${NC}"
    fi
}

# Create users app files
create_users_app() {
    echo -e "${BLUE}[7/8] Setting up users app...${NC}"
    
    # Create models.py with base model
    cat > users/models.py << 'MODELS_EOF'
from django.db import models
from django.contrib.auth.models import AbstractUser, UserManager
from simple_history.models import HistoricalRecords
import uuid


class BaseModel(models.Model):
    """Abstract base model with common fields."""
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        abstract = True


class CustomUserManager(UserManager):
    """Custom user manager with email as the primary identifier."""
    
    def _create_user(self, username, email, password, **extra_fields):
        if not email:
            raise ValueError("You have not provided a valid e-mail address")
        email = self.normalize_email(email)
        user = self.model(email=email, username=username, **extra_fields)
        user.set_password(password)
        user.save(using=self._db)
        return user

    def create_user(self, username=None, email=None, password=None, **extra_fields):
        extra_fields.setdefault("is_staff", False)
        extra_fields.setdefault("is_superuser", False)
        return self._create_user(username, email, password, **extra_fields)

    def create_superuser(self, username=None, email=None, password=None, **extra_fields):
        extra_fields.setdefault("is_staff", True)
        extra_fields.setdefault("is_superuser", True)
        return self._create_user(username, email, password, **extra_fields)


class User(AbstractUser):
    """Custom user model with email as the primary identifier."""
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    email = models.EmailField(blank=True, default="", unique=True)
    first_name = models.CharField(max_length=255, blank=True, default="", null=True)
    last_name = models.CharField(max_length=255, blank=True, default="", null=True)
    username = models.CharField(max_length=255, blank=True, default="", null=True)
    phone_number = models.CharField(max_length=255, blank=True, default="", null=True)
    profile_picture = models.CharField(max_length=255, blank=True, default="", null=True)
    is_verified = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    history = HistoricalRecords()

    objects = CustomUserManager()

    USERNAME_FIELD = "email"
    EMAIL_FIELD = "email"
    REQUIRED_FIELDS = []

    class Meta:
        db_table = "users"
        verbose_name = "User"
        verbose_name_plural = "Users"
        ordering = ["-created_at"]

    def __str__(self):
        if self.first_name and self.last_name:
            return f"{self.first_name} {self.last_name}"
        elif self.username:
            return self.username
        return self.email

    @property
    def full_name(self):
        return f"{self.first_name} {self.last_name}"
MODELS_EOF

    # Create admin.py with proper Unfold forms
    cat > users/admin.py << 'ADMIN_EOF'
from django.contrib import admin
from django.contrib.auth.admin import UserAdmin as BaseUserAdmin
from django.contrib.auth.admin import GroupAdmin as BaseGroupAdmin
from django.contrib.auth.models import Group
from unfold.admin import ModelAdmin
from unfold.forms import AdminPasswordChangeForm, UserChangeForm, UserCreationForm
from simple_history.admin import SimpleHistoryAdmin
from .models import User


# Unregister the default Group admin
admin.site.unregister(Group)


@admin.register(User)
class UserAdmin(SimpleHistoryAdmin, BaseUserAdmin, ModelAdmin):
    """Custom User admin with Unfold forms."""
    form = UserChangeForm
    add_form = UserCreationForm
    change_password_form = AdminPasswordChangeForm
    model = User
    
    list_display = (
        "id",
        "email",
        "first_name",
        "last_name",
        "is_staff",
        "is_active",
        "is_verified",
        "created_at",
    )
    list_filter = (
        "is_staff",
        "is_superuser",
        "is_active",
        "is_verified",
        "created_at",
    )
    search_fields = ("email", "first_name", "last_name", "phone_number")
    ordering = ("-created_at",)
    readonly_fields = ("id", "created_at", "updated_at")
    
    fieldsets = (
        (None, {"fields": ("email", "password")}),
        ("Personal info", {"fields": ("first_name", "last_name", "username", "phone_number", "profile_picture")}),
        ("Permissions", {"fields": ("is_active", "is_staff", "is_superuser", "is_verified", "groups", "user_permissions")}),
        ("Important dates", {"fields": ("last_login", "date_joined")}),
        ("Metadata", {"fields": ("id", "created_at", "updated_at"), "classes": ("collapse",)}),
    )
    
    add_fieldsets = (
        (None, {
            "classes": ("wide",),
            "fields": ("email", "password1", "password2", "first_name", "last_name", "is_staff", "is_active"),
        }),
    )


@admin.register(Group)
class GroupAdmin(SimpleHistoryAdmin, BaseGroupAdmin, ModelAdmin):
    """Group admin with Unfold styling."""
    pass
ADMIN_EOF

    # Create urls.py for users app
    if [ "$INCLUDE_DRF" = true ]; then
        # Create forms.py
        cat > users/forms.py << 'FORMS_EOF'
from django.contrib.auth.forms import UserCreationForm, UserChangeForm
from .models import User


class CustomUserCreationForm(UserCreationForm):
    class Meta:
        model = User
        fields = ("email",)


class CustomUserChangeForm(UserChangeForm):
    class Meta:
        model = User
        fields = ("email",)


class SignupForm(UserCreationForm):
    class Meta:
        model = User
        fields = (
            "email",
            "first_name",
            "last_name",
            "phone_number",
            "password1",
            "password2",
        )
FORMS_EOF

        # Create serializers.py
        cat > users/serializers.py << 'SERIALIZERS_EOF'
from rest_framework import serializers
from .models import User


class UserCreateInputSerializer(serializers.Serializer):
    """Serializer for user registration input."""
    first_name = serializers.CharField(max_length=255)
    last_name = serializers.CharField(max_length=255)
    email = serializers.EmailField()
    phone_number = serializers.CharField(max_length=20, required=False, allow_blank=True)
    password1 = serializers.CharField(max_length=128, write_only=True)
    password2 = serializers.CharField(max_length=128, write_only=True)

    def validate(self, data):
        if data["password1"] != data["password2"]:
            raise serializers.ValidationError({"password2": "Passwords do not match."})
        return data


class UserSerializer(serializers.ModelSerializer):
    """Basic user serializer."""
    class Meta:
        model = User
        fields = (
            "id",
            "first_name",
            "last_name",
            "email",
            "phone_number",
        )
        read_only_fields = ("id",)


class ProfileSerializer(serializers.ModelSerializer):
    """User profile serializer with full details."""
    full_name = serializers.CharField(read_only=True)
    
    class Meta:
        model = User
        fields = (
            "id",
            "email",
            "first_name",
            "last_name",
            "full_name",
            "phone_number",
            "profile_picture",
            "is_verified",
            "created_at",
        )
        read_only_fields = ("id", "is_verified", "created_at")


class ProfileUpdateSerializer(serializers.ModelSerializer):
    """Serializer for updating user profile."""
    class Meta:
        model = User
        fields = (
            "first_name",
            "last_name",
            "phone_number",
            "profile_picture",
        )
SERIALIZERS_EOF

        # Create views.py
        cat > users/views.py << 'VIEWS_EOF'
from django.http import JsonResponse
from rest_framework.decorators import api_view, authentication_classes, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework import status
from drf_spectacular.utils import extend_schema
from .models import User
from .forms import SignupForm
from .serializers import (
    ProfileSerializer,
    ProfileUpdateSerializer,
    UserCreateInputSerializer,
)


@extend_schema(
    responses={200: ProfileSerializer, 401: "Unauthorized"},
    description="Get the authenticated user's profile",
    tags=["Auth"],
)
@api_view(["GET"])
def my_account(request):
    """Get current user's profile."""
    serializer = ProfileSerializer(request.user)
    return JsonResponse({"data": serializer.data})


@extend_schema(
    request=ProfileUpdateSerializer,
    responses={200: ProfileSerializer, 400: "Validation errors"},
    description="Update the authenticated user's profile",
    tags=["Auth"],
)
@api_view(["PATCH"])
def update_profile(request):
    """Update current user's profile."""
    serializer = ProfileUpdateSerializer(request.user, data=request.data, partial=True)
    if serializer.is_valid():
        serializer.save()
        return JsonResponse({"data": ProfileSerializer(request.user).data})
    return JsonResponse({"errors": serializer.errors}, status=status.HTTP_400_BAD_REQUEST)


@extend_schema(
    request=UserCreateInputSerializer,
    responses={201: {"description": "User created successfully"}, 400: "Validation errors"},
    description="Register a new user account",
    tags=["Auth"],
)
@api_view(["POST"])
@authentication_classes([])
@permission_classes([])
def signup(request):
    """Register a new user."""
    data = request.data
    form = SignupForm({
        "email": data.get("email"),
        "first_name": data.get("first_name"),
        "last_name": data.get("last_name"),
        "phone_number": data.get("phone_number"),
        "password1": data.get("password1"),
        "password2": data.get("password2"),
    })
    
    if form.is_valid():
        user = form.save()
        user.is_active = True  # Set to False if email verification required
        user.save()
        return JsonResponse(
            {"message": "User created successfully"},
            status=status.HTTP_201_CREATED
        )
    
    return JsonResponse(
        {"errors": form.errors},
        status=status.HTTP_400_BAD_REQUEST
    )
VIEWS_EOF

        # Create urls.py with auth endpoints
        cat > users/urls.py << 'USERS_URLS_EOF'
from django.urls import path
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView, TokenVerifyView
from . import views

app_name = "users"

urlpatterns = [
    # JWT Token endpoints
    path("token/", TokenObtainPairView.as_view(), name="token_obtain_pair"),
    path("token/refresh/", TokenRefreshView.as_view(), name="token_refresh"),
    path("token/verify/", TokenVerifyView.as_view(), name="token_verify"),
    
    # Auth endpoints
    path("auth/signup/", views.signup, name="signup"),
    path("auth/me/", views.my_account, name="my_account"),
    path("auth/me/update/", views.update_profile, name="update_profile"),
]
USERS_URLS_EOF
    else
        cat > users/urls.py << 'USERS_URLS_SIMPLE_EOF'
from django.urls import path

app_name = "users"

urlpatterns = []
USERS_URLS_SIMPLE_EOF

        # Create basic forms.py for non-DRF projects
        cat > users/forms.py << 'FORMS_SIMPLE_EOF'
from django.contrib.auth.forms import UserCreationForm, UserChangeForm
from .models import User


class CustomUserCreationForm(UserCreationForm):
    class Meta:
        model = User
        fields = ("email",)


class CustomUserChangeForm(UserChangeForm):
    class Meta:
        model = User
        fields = ("email",)
FORMS_SIMPLE_EOF
    fi

    # Add AUTH_USER_MODEL to settings
    echo "" >> core/settings.py
    echo "# Custom User Model" >> core/settings.py
    echo 'AUTH_USER_MODEL = "users.User"' >> core/settings.py

    echo -e "${GREEN}✓ Users app configured${NC}"
}

# Create additional files
create_additional_files() {
    echo -e "${BLUE}[8/8] Creating additional files...${NC}"
    
    # Create .env.example
    cat > .env.example << 'ENV_EOF'
# Django Settings
DEBUG=True
SECRET_KEY=your-secret-key-change-in-production
ALLOWED_HOSTS=localhost,127.0.0.1

# Site Settings
SITE_TITLE=Admin Portal
SITE_HEADER=Admin
ENVIRONMENT=Development

# Database (MySQL - if using --mysql)
DB_NAME=django_db
DB_USER=root
DB_PASSWORD=
DB_HOST=localhost
DB_PORT=3306

# MinIO Configuration
USE_MINIO=False
MINIO_ENDPOINT=localhost:9000
MINIO_ACCESS_KEY=minio
MINIO_SECRET_KEY=minio123
MINIO_USE_HTTPS=False
MINIO_REGION=us-east-1
MINIO_AUTO_CREATE_MEDIA_BUCKET=True
MINIO_AUTO_CREATE_STATIC_BUCKET=True
MINIO_MEDIA_BUCKET_NAME=media-bucket
MINIO_STATIC_BUCKET_NAME=static-bucket

# Celery (if using --celery)
CELERY_BROKER_URL=redis://localhost:6379/0

# CORS
CORS_ALLOWED_ORIGINS=http://localhost:3000,http://127.0.0.1:3000
CORS_ALLOW_ALL_ORIGINS=False

# CSRF
CSRF_TRUSTED_ORIGINS=http://localhost:8000,http://127.0.0.1:8000

# Logging
DJANGO_LOG_LEVEL=INFO

# API Settings (if using --drf)
API_TITLE=API Documentation
API_DESCRIPTION=API Documentation
ENV_EOF

    # Copy to .env
    cp .env.example .env

    # Create .gitignore
    cat > .gitignore << 'GITIGNORE_EOF'
# Python
__pycache__/
*.py[cod]
*$py.class
*.so
.Python
.venv/
venv/
ENV/
.uv/

# Django
*.log
local_settings.py
db.sqlite3
*.sqlite3
media/
staticfiles/

# Environment
.env
.env.local
.env.*.local

# IDE
.idea/
.vscode/
*.swp
*.swo
*~

# OS
.DS_Store
Thumbs.db

# Coverage
htmlcov/
.coverage
.coverage.*

# pytest
.pytest_cache/

# mypy
.mypy_cache/

# Celery
celerybeat-schedule
celerybeat.pid

# Logs
logs/*.log
!logs/.gitkeep
*.log
GITIGNORE_EOF

    # Create empty static files
    touch static/css/style.css
    touch static/js/script.js

    # Create README.md
    cat > README.md << README_EOF
# $PROJECT_NAME

Django project generated with UV.

## Quick Start

\`\`\`bash
# Install dependencies
uv sync

# Create .env file (copy from .env.example)
cp .env.example .env

# Run migrations
uv run python manage.py migrate

# Create superuser
uv run python manage.py createsuperuser

# Run development server
uv run python manage.py runserver
\`\`\`

## Features

- Django Unfold Admin Theme
- MinIO Storage Integration
- Simple History for Audit Trails
- Django Mirage Fields for Encryption
- Custom User Model with UUID
README_EOF

    if [ "$INCLUDE_CELERY" = true ]; then
        cat >> README.md << 'CELERY_README_EOF'
- Celery with Redis for Background Tasks
- Celery Beat for Scheduled Tasks
CELERY_README_EOF
    fi

    if [ "$INCLUDE_DRF" = true ]; then
        cat >> README.md << 'DRF_README_EOF'
- Django REST Framework
- JWT Authentication
- DRF Spectacular for API Docs
DRF_README_EOF
    fi

    # Create startup script
    cat > start.sh << 'START_EOF'
#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}Starting Development Server...${NC}\n"

# Function to cleanup on exit
cleanup() {
    echo -e "\n${YELLOW}Shutting down services...${NC}"
    kill $(jobs -p) 2>/dev/null
    exit
}

trap cleanup SIGINT SIGTERM

START_EOF

    if [ "$INCLUDE_CELERY" = true ]; then
        cat >> start.sh << 'CELERY_START_EOF'
# Start Redis Docker Container
echo -e "${GREEN}[1/3] Starting Redis Docker Container...${NC}"
docker start redis 2>/dev/null || docker run -d --name redis -p 6379:6379 redis:latest
sleep 2

if docker ps | grep -q redis; then
    echo -e "${GREEN}✓ Redis container started successfully${NC}\n"
else
    echo -e "${RED}✗ Failed to start Redis container${NC}"
    exit 1
fi

# Start Celery Worker
echo -e "${GREEN}[2/3] Starting Celery Worker...${NC}"
uv run celery -A core worker --loglevel=info &
CELERY_PID=$!
sleep 3

if ps -p $CELERY_PID > /dev/null; then
    echo -e "${GREEN}✓ Celery worker started successfully (PID: $CELERY_PID)${NC}\n"
else
    echo -e "${RED}✗ Failed to start Celery worker${NC}"
    exit 1
fi

# Start Django Server
echo -e "${GREEN}[3/3] Starting Django Server...${NC}"
CELERY_START_EOF
    else
        cat >> start.sh << 'NO_CELERY_START_EOF'
echo -e "${GREEN}Starting Django Server...${NC}"
NO_CELERY_START_EOF
    fi

    cat >> start.sh << 'START_END_EOF'
uv run python manage.py migrate
uv run python manage.py collectstatic --noinput
uv run python manage.py runserver 0.0.0.0:8000

cleanup
START_END_EOF

    chmod +x start.sh

    # Create production start script
    cat > start-prod.sh << 'PROD_START_EOF'
#!/bin/bash

set -e

echo "Running migrations..."
uv run python manage.py migrate --noinput

echo "Collecting static files..."
uv run python manage.py collectstatic --noinput

echo "Starting Gunicorn..."
uv run gunicorn core.wsgi:application \
    --bind 0.0.0.0:8000 \
    --workers 4 \
    --threads 2 \
    --worker-class gthread \
    --worker-tmp-dir /dev/shm \
    --access-logfile logs/access.log \
    --error-logfile logs/error.log \
    --capture-output \
    --enable-stdio-inheritance
PROD_START_EOF

    chmod +x start-prod.sh

    echo -e "${GREEN}✓ Additional files created${NC}"
}

# Print summary
print_summary() {
    echo ""
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                    Project Created Successfully              ║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${GREEN}Project:${NC} $PROJECT_NAME"
    echo -e "${GREEN}Location:${NC} $(pwd)"
    echo ""
    echo -e "${YELLOW}Included Features:${NC}"
    echo "  ✓ Django Unfold Admin"
    echo "  ✓ MinIO Storage Integration"
    echo "  ✓ Django Simple History"
    echo "  ✓ Django Mirage Fields"
    echo "  ✓ Custom User Model (UUID)"
    echo "  ✓ CORS Headers"
    echo "  ✓ WhiteNoise Static Files"
    
    if [ "$INCLUDE_CELERY" = true ]; then
        echo "  ✓ Celery + Redis"
        echo "  ✓ Celery Beat"
    fi
    
    if [ "$INCLUDE_DRF" = true ]; then
        echo "  ✓ Django REST Framework"
        echo "  ✓ JWT Authentication"
        echo "  ✓ DRF Spectacular"
    fi
    
    if [ "$INCLUDE_MYSQL" = true ]; then
        echo "  ✓ MySQL Database"
    else
        echo "  ✓ SQLite Database"
    fi
    
    echo ""
    echo -e "${YELLOW}Next Steps:${NC}"
    echo "  1. cd $PROJECT_NAME"
    echo "  2. cp .env.example .env  (and edit as needed)"
    echo "  3. uv run python manage.py migrate"
    echo "  4. uv run python manage.py createsuperuser"
    echo "  5. ./start.sh  (or uv run python manage.py runserver)"
    echo ""
}

# Main function
main() {
    print_banner
    parse_args "$@"
    check_prerequisites
    init_project
    build_dependencies
    create_django_project
    create_settings
    create_urls
    create_celery_config
    create_users_app
    create_additional_files
    print_summary
}

# Run main
main "$@"
