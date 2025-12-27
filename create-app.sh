#!/bin/bash

# ============================================================================
# Django App Generator
# Description: Creates a new Django app with standard patterns
# ============================================================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

if [ -z "$1" ]; then
    echo -e "${RED}Usage:${NC} $0 <app_name>"
    echo -e "${YELLOW}Example:${NC} $0 documents"
    exit 1
fi

APP_NAME=$1
APP_NAME_TITLE=$(echo "$APP_NAME" | sed 's/.*/\u&/')

echo -e "${BLUE}Creating app: ${APP_NAME}${NC}"

# Create the app
uv run python manage.py startapp "$APP_NAME"

# Create models.py with base patterns
cat > "$APP_NAME/models.py" << EOF
from django.db import models
from simple_history.models import HistoricalRecords
from mirage import fields
import uuid


class BaseModel(models.Model):
    """Abstract base model with common fields."""
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        abstract = True


# Example model - customize as needed
class ${APP_NAME_TITLE}(BaseModel):
    """${APP_NAME_TITLE} model."""
    name = models.CharField(max_length=255)
    description = models.TextField(blank=True, null=True)
    is_active = models.BooleanField(default=True)
    history = HistoricalRecords()

    def __str__(self):
        return self.name

    class Meta:
        verbose_name = "${APP_NAME_TITLE}"
        verbose_name_plural = "${APP_NAME_TITLE}s"
        ordering = ["-created_at"]
        db_table = "${APP_NAME}"
EOF

# Create admin.py with Unfold patterns
cat > "$APP_NAME/admin.py" << EOF
from django.contrib import admin
from unfold.admin import ModelAdmin
from simple_history.admin import SimpleHistoryAdmin
from .models import ${APP_NAME_TITLE}


@admin.register(${APP_NAME_TITLE})
class ${APP_NAME_TITLE}Admin(SimpleHistoryAdmin, ModelAdmin):
    list_display = ("name", "is_active", "created_at", "updated_at")
    list_filter = ("is_active", "created_at")
    search_fields = ("name", "description")
    ordering = ("-created_at",)
    readonly_fields = ("id", "created_at", "updated_at")
    
    fieldsets = (
        (None, {
            "fields": ("name", "description", "is_active")
        }),
        ("Metadata", {
            "fields": ("id", "created_at", "updated_at"),
            "classes": ("collapse",)
        }),
    )
EOF

# Create urls.py
cat > "$APP_NAME/urls.py" << EOF
from django.urls import path

app_name = "${APP_NAME}"

urlpatterns = [
    # Add your URL patterns here
]
EOF

# Create serializers.py if DRF is installed
if python -c "import rest_framework" 2>/dev/null; then
cat > "$APP_NAME/serializers.py" << EOF
from rest_framework import serializers
from .models import ${APP_NAME_TITLE}


class ${APP_NAME_TITLE}Serializer(serializers.ModelSerializer):
    class Meta:
        model = ${APP_NAME_TITLE}
        fields = "__all__"
        read_only_fields = ("id", "created_at", "updated_at")


class ${APP_NAME_TITLE}CreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = ${APP_NAME_TITLE}
        fields = ("name", "description", "is_active")
EOF

cat > "$APP_NAME/views.py" << EOF
from rest_framework import viewsets, permissions
from .models import ${APP_NAME_TITLE}
from .serializers import ${APP_NAME_TITLE}Serializer, ${APP_NAME_TITLE}CreateSerializer


class ${APP_NAME_TITLE}ViewSet(viewsets.ModelViewSet):
    queryset = ${APP_NAME_TITLE}.objects.all()
    permission_classes = [permissions.IsAuthenticated]
    
    def get_serializer_class(self):
        if self.action in ["create", "update", "partial_update"]:
            return ${APP_NAME_TITLE}CreateSerializer
        return ${APP_NAME_TITLE}Serializer
EOF

# Update urls.py with router
cat > "$APP_NAME/urls.py" << EOF
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import ${APP_NAME_TITLE}ViewSet

app_name = "${APP_NAME}"

router = DefaultRouter()
router.register(r"${APP_NAME}", ${APP_NAME_TITLE}ViewSet, basename="${APP_NAME}")

urlpatterns = [
    path("", include(router.urls)),
]
EOF
fi

# Create tasks.py for Celery
if python -c "import celery" 2>/dev/null; then
cat > "$APP_NAME/tasks.py" << EOF
from celery import shared_task


@shared_task
def example_${APP_NAME}_task():
    """Example Celery task for ${APP_NAME} app."""
    # Add your task logic here
    return "Task completed"
EOF
fi

# Create tests.py
cat > "$APP_NAME/tests.py" << EOF
from django.test import TestCase
from .models import ${APP_NAME_TITLE}


class ${APP_NAME_TITLE}ModelTest(TestCase):
    def setUp(self):
        self.item = ${APP_NAME_TITLE}.objects.create(
            name="Test Item",
            description="Test Description"
        )

    def test_str_representation(self):
        self.assertEqual(str(self.item), "Test Item")

    def test_default_is_active(self):
        self.assertTrue(self.item.is_active)
EOF

echo ""
echo -e "${GREEN}✓ App '${APP_NAME}' created successfully!${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "  1. Add '${APP_NAME}' to INSTALLED_APPS in core/settings.py"
echo "  2. Customize models in ${APP_NAME}/models.py"
echo "  3. Run: uv run python manage.py makemigrations ${APP_NAME}"
echo "  4. Run: uv run python manage.py migrate"
echo ""
