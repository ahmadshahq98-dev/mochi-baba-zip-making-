
#!/usr/bin/env bash
set -euo pipefail

OWNER="ahmadshahq98-dev"
REPO="mochi-baba-zip-making-"
BRANCH="main"
ROOT="mochi-baba"
COMMIT_MSG="Add mochi-baba full project scaffold (MVP)"
FORCE_PUSH="--force"

echo "Owner: ${OWNER}"
echo "Repo:  ${REPO}"
echo "Branch to push: ${BRANCH}"
echo "Local project dir: ${ROOT}"
echo
read -p "Proceed? This will create local files and FORCE push to ${OWNER}/${REPO} ${BRANCH} (yes/no): " yn
if [[ "$yn" != "yes" ]]; then
  echo "Aborted."
  exit 1
fi

if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  REMOTE="https://${GITHUB_TOKEN}@github.com/${OWNER}/${REPO}.git"
  API_AUTH_HEADER="Authorization: token ${GITHUB_TOKEN}"
  USE_API="yes"
else
  REMOTE="git@github.com:${OWNER}/${REPO}.git"
  USE_API="no"
fi

echo "Using remote: ${REMOTE}"
echo

if [[ "$USE_API" == "yes" ]]; then
  echo "Checking if repository ${OWNER}/${REPO} exists..."
  REPO_STATUS=$(curl -s -o /dev/null -w "%{http_code}" -H "${API_AUTH_HEADER}" "https://api.github.com/repos/${OWNER}/${REPO}" || true)
  if [[ "$REPO_STATUS" == "404" ]]; then
    echo "Repository not found. Attempting to create it (private)..."
    CREATE_PAYLOAD="{\"name\":\"${REPO}\",\"private\":true,\"auto_init\":false}"
    CR_STATUS=$(curl -s -o /dev/null -w "%{http_code}" -H "Accept: application/vnd.github+json" -H "${API_AUTH_HEADER}" -d "${CREATE_PAYLOAD}" "https://api.github.com/user/repos" || true)
    if [[ "$CR_STATUS" =~ ^2 ]]; then
      echo "Repository created successfully."
    else
      echo "Failed to create repository via API (status ${CR_STATUS}). Ensure GITHUB_TOKEN has repo scope or create the repo manually."
      echo "Continuing — push may fail if remote doesn't exist."
    fi
  else
    echo "Repository exists or check returned status ${REPO_STATUS}."
  fi
fi

if [[ -d "${ROOT}" ]]; then
  echo "Removing existing local directory ${ROOT}..."
  rm -rf "${ROOT}"
fi

mkdir -p "${ROOT}"

mkd() { mkdir -p "$1"; }

# create minimal project scaffold (manage.py, mochi_baba package, apps skeletons, templates, static)
cat > "${ROOT}/manage.py" <<'PY'
#!/usr/bin/env python
import os
import sys

def main():
    os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'mochi_baba.settings')
    try:
        from django.core.management import execute_from_command_line
    except ImportError as exc:
        raise ImportError(
            "Couldn't import Django. Are you sure it's installed and "
            "available on your PYTHONPATH environment variable? Did you "
            "forget to activate a virtual environment?"
        ) from exc
    execute_from_command_line(sys.argv)

if __name__ == '__main__':
    main()
PY
chmod +x "${ROOT}/manage.py"

mkd "${ROOT}/mochi_baba"
cat > "${ROOT}/mochi_baba/__init__.py" <<'PY'
# mochi_baba package
PY

cat > "${ROOT}/mochi_baba/asgi.py" <<'PY'
import os
from django.core.asgi import get_asgi_application
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'mochi_baba.settings')
application = get_asgi_application()
PY

cat > "${ROOT}/mochi_baba/wsgi.py" <<'PY'
import os
from django.core.wsgi import get_wsgi_application
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'mochi_baba.settings')
application = get_wsgi_application()
PY

cat > "${ROOT}/mochi_baba/settings.py" <<'PY'
import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
SECRET_KEY = 'replace-me-with-secure-secret'
DEBUG = True
ALLOWED_HOSTS = ['*']

INSTALLED_APPS = [
    'django.contrib.admin','django.contrib.auth','django.contrib.contenttypes',
    'django.contrib.sessions','django.contrib.messages','django.contrib.staticfiles',
    'django.contrib.sites',
    'rest_framework','crispy_forms','crispy_bootstrap5','allauth','allauth.account','allauth.socialaccount',
    'accounts','products','cart','orders','payments',
]

SITE_ID = 1

MIDDLEWARE = [
    'django.middleware.security.SecurityMiddleware',
    'django.contrib.sessions.middleware.SessionMiddleware','django.middleware.common.CommonMiddleware',
    'django.middleware.csrf.CsrfViewMiddleware','django.contrib.auth.middleware.AuthenticationMiddleware',
    'django.contrib.messages.middleware.MessageMiddleware','django.middleware.clickjacking.XFrameOptionsMiddleware',
]

ROOT_URLCONF = 'mochi_baba.urls'
TEMPLATES = [{
    'BACKEND': 'django.template.backends.django.DjangoTemplates',
    'DIRS': [BASE_DIR / 'templates'],
    'APP_DIRS': True,
    'OPTIONS': {'context_processors': [
        'django.template.context_processors.debug','django.template.context_processors.request',
        'django.contrib.auth.context_processors.auth','django.contrib.messages.context_processors.messages',]},
}]

WSGI_APPLICATION = 'mochi_baba.wsgi.application'

DATABASES = {'default': {'ENGINE': 'django.db.backends.sqlite3','NAME': BASE_DIR / 'db.sqlite3'}}

AUTH_PASSWORD_VALIDATORS = [{'NAME': 'django.contrib.auth.password_validation.UserAttributeSimilarityValidator',},
{'NAME': 'django.contrib.auth.password_validation.MinimumLengthValidator',},
{'NAME': 'django.contrib.auth.password_validation.CommonPasswordValidator',},
{'NAME': 'django.contrib.auth.password_validation.NumericPasswordValidator',},]

LANGUAGE_CODE = 'en-us'
TIME_ZONE = 'UTC'
USE_TZ = True

STATIC_URL = '/static/'
STATICFILES_DIRS = [BASE_DIR / 'static']
MEDIA_URL = '/media/'
MEDIA_ROOT = BASE_DIR / 'media'

DEFAULT_AUTO_FIELD = 'django.db.models.BigAutoField'

EMAIL_BACKEND = 'django.core.mail.backends.console.EmailBackend'
DEFAULT_FROM_EMAIL = 'mochi-baba <no-reply@mochi-baba.local>'
PY

cat > "${ROOT}/mochi_baba/urls.py" <<'PY'
from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static

urlpatterns = [
    path('admin/', admin.site.urls),
    path('accounts/', include('allauth.urls')),
    path('', include('products.urls')),
    path('cart/', include('cart.urls')),
    path('orders/', include('orders.urls')),
    path('payments/', include('payments.urls')),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
PY

# apps skeletons
mkd "${ROOT}/accounts/templates/accounts"
mkd "${ROOT}/products/templates/products"
mkd "${ROOT}/cart/templates/cart"
mkd "${ROOT}/orders/templates/orders"
mkd "${ROOT}/payments/templates/payments"
mkd "${ROOT}/static/css"
mkd "${ROOT}/static/js"
mkd "${ROOT}/products/management/commands"

cat > "${ROOT}/accounts/__init__.py" <<'PY'
# accounts app
PY
cat > "${ROOT}/accounts/apps.py" <<'PY'
from django.apps import AppConfig
class AccountsConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'accounts'
PY
cat > "${ROOT}/accounts/models.py" <<'PY'
from django.db import models
from django.contrib.auth.models import User

class Profile(models.Model):
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='profile')
    phone = models.CharField(max_length=30, blank=True)
    default_address = models.TextField(blank=True)
    def __str__(self):
        return self.user.get_full_name() or self.user.email
PY
cat > "${ROOT}/accounts/admin.py" <<'PY'
from django.contrib import admin
from .models import Profile
admin.site.register(Profile)
PY
cat > "${ROOT}/accounts/views.py" <<'PY'
from django.shortcuts import render, redirect
from django.contrib.auth.decorators import login_required
from .forms import ProfileForm
@login_required
def profile_view(request):
    if request.method == 'POST':
        form = ProfileForm(request.POST, instance=request.user)
        if form.is_valid():
            form.save()
            return redirect('accounts:profile')
    else:
        form = ProfileForm(instance=request.user)
    return render(request, 'accounts/profile.html', {'form': form})
PY
cat > "${ROOT}/accounts/forms.py" <<'PY'
from django import forms
from django.contrib.auth.models import User
class ProfileForm(forms.ModelForm):
    class Meta:
        model = User
        fields = ['first_name','last_name','email']
PY
cat > "${ROOT}/accounts/templates/accounts/profile.html" <<'PY'
{% extends "base.html" %}
{% block content %}
<div class="container mt-4">
  <h2>Profile</h2>
  <form method="post">{% csrf_token %}
    {{ form.as_p }}
    <button class="btn btn-primary">Save</button>
  </form>
</div>
{% endblock %}
PY

# products
cat > "${ROOT}/products/__init__.py" <<'PY'
# products app
PY
cat > "${ROOT}/products/apps.py" <<'PY'
from django.apps import AppConfig
class ProductsConfig(AppConfig):
    default_auto_field = 'django.db.models.BigAutoField'
    name = 'products'
PY
cat > "${ROOT}/products/models.py" <<'PY'
from django.db import models

class Category(models.Model):
    name = models.CharField(max_length=120)
    slug = models.SlugField(unique=True)
    parent = models.ForeignKey('self', null=True, blank=True, on_delete=models.SET_NULL, related_name='children')
    def __str__(self):
        return self.name

class Product(models.Model):
    title = models.CharField(max_length=255)
    slug = models.SlugField(unique=True)
    description = models.TextField(blank=True)
    price = models.DecimalField(max_digits=10, decimal_places=2)
    discount_price = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    stock = models.PositiveIntegerField(default=0)
    is_featured = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    def __str__(self):
        return self.title
    def get_price(self):
        return self.discount_price if self.discount_price else self.price
PY
cat > "${ROOT}/products/admin.py" <<'PY'
from django.contrib import admin
from .models import Category, Product
admin.site.register(Category)
admin.site.register(Product)
PY
cat > "${ROOT}/products/urls.py" <<'PY'
from django.urls import path
from . import views
app_name = 'products'
urlpatterns = [
    path('', views.home, name='home'),
    path('product/<slug:slug>/', views.product_detail, name='product_detail'),
]
PY
cat > "${ROOT}/products/views.py" <<'PY'
from django.shortcuts import render, get_object_or_404
from .models import Product

def home(request):
    featured = Product.objects.filter(is_featured=True)[:12]
    latest = Product.objects.order_by('-created_at')[:12]
    return render(request, 'products/home.html', {'featured': featured, 'latest': latest})

def product_detail(request, slug):
    product = get_object_or_404(Product, slug=slug)
    return render(request, 'products/product_detail.html', {'product': product})
PY
cat > "${ROOT}/products/templates/products/home.html" <<'PY'
{% extends "base.html" %}
{% block content %}
<div class="container mt-4">
  <h3>Featured</h3>
  <div class="row">
    {% for p in featured %}
    <div class="col-md-3 mb-3"><div class="card h-100">
      <div class="card-body">
        <h5 class="card-title">{{ p.title }}</h5>
        <p class="card-text">PKR {{ p.get_price }}</p>
      </div></div></div>
    {% endfor %}
  </div>
</div>
{% endblock %}
PY
cat > "${ROOT}/products/templates/products/product_detail.html" <<'PY'
{% extends "base.html" %}
{% block content %}
<div class="container mt-4">
  <h2>{{ product.title }}</h2>
  <p>PKR {{ product.get_price }}</p>
  <p>{{ product.description }}</p>
</div>
{% endblock %}
PY

# cart stub
cat > "${ROOT}/cart/__init__.py" <<'PY'
# cart app
PY
cat > "${ROOT}/cart/urls.py" <<'PY'
from django.urls import path
from . import views
app_name = 'cart'
urlpatterns = [
    path('', views.view_cart, name='view_cart'),
]
PY
cat > "${ROOT}/cart/views.py" <<'PY'
from django.shortcuts import render
def view_cart(request):
    return render(request, 'cart/cart.html', {})
PY
cat > "${ROOT}/cart/templates/cart/cart.html" <<'PY'
{% extends "base.html" %}
{% block content %}
<div class="container mt-4"><h3>Cart (stub)</h3></div>
{% endblock %}
PY

# orders stub
cat > "${ROOT}/orders/__init__.py" <<'PY'
# orders app
PY
cat > "${ROOT}/orders/urls.py" <<'PY'
from django.urls import path
from . import views
app_name='orders'
urlpatterns = [path('', views.order_list, name='order_list')]
PY
cat > "${ROOT}/orders/views.py" <<'PY'
from django.shortcuts import render
def order_list(request):
    return render(request, 'orders/list.html', {})
PY
cat > "${ROOT}/orders/templates/orders/list.html" <<'PY'
{% extends "base.html" %}
{% block content %}
<div class="container mt-4"><h3>Orders (stub)</h3></div>
{% endblock %}
PY

# base template and static
mkd "${ROOT}/templates"
cat > "${ROOT}/templates/base.html" <<'PY'
<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>mochi-baba</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="{% static 'css/site.css' %}" rel="stylesheet">
  </head>
  <body>
    <nav class="navbar navbar-expand-lg navbar-light bg-light fixed-top">
      <div class="container">
        <a class="navbar-brand" href="{% url 'products:home' %}">mochi-baba</a>
      </div>
    </nav>
    <main>
      {% block content %}{% endblock %}
    </main>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/js/bootstrap.bundle.min.js"></script>
  </body>
</html>
PY
cat > "${ROOT}/static/css/site.css" <<'PY'
body { padding-top: 70px; }
PY

# requirements and README
cat > "${ROOT}/requirements.txt" <<'PY'
Django>=4.2,<5
djangorestframework
django-allauth
Pillow
stripe
crispy-bootstrap5
requests
python-dotenv
gunicorn
Faker
PY
cat > "${ROOT}/README.md" <<'PY'
mochi-baba - Django e-commerce scaffold (MVP)
PY

# Initialize git, commit, and push
cd "${ROOT}"
git init
git checkout -b "${BRANCH}"
git add .
git commit -m "${COMMIT_MSG}"

git remote remove origin 2>/dev/null || true
git remote add origin "${REMOTE}"

echo "Pushing to ${REMOTE} ${BRANCH} (force)..."
git push ${FORCE_PUSH} origin "${BRANCH}"

echo "Push complete."

