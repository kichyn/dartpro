#!/bin/bash

# Deployment Script for Dart Backend Framework Applications
# This script helps deploy Dart backend applications to various platforms

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to deploy to local server
deploy_local() {
    print_info "Deploying to local server..."

    # Build the application
    print_info "Building application..."
    dart compile exe lib/main.dart -o build/app

    # Create deployment directory
    mkdir -p deploy
    cp build/app deploy/
    cp -r config/ deploy/ 2>/dev/null || true
    cp .env deploy/ 2>/dev/null || true

    # Create systemd service file
    cat > deploy/app.service << EOF
[Unit]
Description=Dart Backend Application
After=network.target

[Service]
Type=simple
User=$USER
WorkingDirectory=$(pwd)/deploy
ExecStart=$(pwd)/deploy/app
Restart=always
RestartSec=3
Environment=NODE_ENV=production

[Install]
WantedBy=multi-user.target
EOF

    print_success "Local deployment prepared in ./deploy directory"
    print_info "To install the service:"
    echo "  sudo cp deploy/app.service /etc/systemd/system/"
    echo "  sudo systemctl daemon-reload"
    echo "  sudo systemctl enable app"
    echo "  sudo systemctl start app"
}

# Function to deploy to Docker
deploy_docker() {
    print_info "Deploying with Docker..."

    # Check if Docker is installed
    if ! command_exists docker; then
        print_error "Docker is not installed"
        exit 1
    fi

    # Create Dockerfile if it doesn't exist
    if [ ! -f "Dockerfile" ]; then
        print_info "Creating Dockerfile..."
        cat > Dockerfile << 'EOF'
FROM dart:stable AS build

WORKDIR /app
COPY pubspec.* ./
RUN dart pub get

COPY . .
RUN dart pub get --offline
RUN dart compile exe bin/main.dart -o bin/server

FROM debian:stable-slim
RUN apt-get update && apt-get install -y ca-certificates && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=build /app/bin/server /app/bin/server
COPY --from=build /app/config /app/config
COPY --from=build /app/.env /app/.env

EXPOSE 3000
CMD ["/app/bin/server"]
EOF
    fi

    # Create docker-compose.yml if it doesn't exist
    if [ ! -f "docker-compose.yml" ]; then
        print_info "Creating docker-compose.yml..."
        cat > docker-compose.yml << 'EOF'
version: '3.8'

services:
  app:
    build: .
    ports:
      - "3000:3000"
    environment:
      - NODE_ENV=production
    env_file:
      - .env
    depends_on:
      - db
    restart: unless-stopped

  db:
    image: postgres:13
    environment:
      POSTGRES_DB: myapp
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: password
    volumes:
      - postgres_data:/var/lib/postgresql/data
    ports:
      - "5432:5432"
    restart: unless-stopped

volumes:
  postgres_data:
EOF
    fi

    # Build and run
    print_info "Building Docker image..."
    docker-compose build

    print_info "Starting services..."
    docker-compose up -d

    print_success "Application deployed with Docker"
    print_info "Check status: docker-compose ps"
    print_info "View logs: docker-compose logs -f"
}

# Function to deploy to Heroku
deploy_heroku() {
    print_info "Deploying to Heroku..."

    # Check if Heroku CLI is installed
    if ! command_exists heroku; then
        print_error "Heroku CLI is not installed"
        print_info "Install from: https://devcenter.heroku.com/articles/heroku-cli"
        exit 1
    fi

    # Create Procfile if it doesn't exist
    if [ ! -f "Procfile" ]; then
        print_info "Creating Procfile..."
        echo "web: dart bin/main.dart" > Procfile
    fi

    # Create app.json for Heroku
    if [ ! -f "app.json" ]; then
        print_info "Creating app.json..."
        cat > app.json << 'EOF'
{
  "name": "dart-backend-app",
  "description": "A Dart backend application",
  "keywords": ["dart", "backend", "api"],
  "website": "https://github.com/yourusername/yourrepo",
  "repository": "https://github.com/yourusername/yourrepo",
  "env": {
    "DART_ENV": "production"
  },
  "buildpacks": [
    {
      "url": "https://github.com/Flutterando/heroku-dart-buildpack"
    }
  ]
}
EOF
    fi

    # Check if already logged in
    if ! heroku auth:whoami >/dev/null 2>&1; then
        print_info "Please login to Heroku:"
        heroku login
    fi

    # Create app if not exists
    if [ -z "$HEROKU_APP_NAME" ]; then
        read -p "Enter Heroku app name: " HEROKU_APP_NAME
    fi

    if ! heroku apps:info --app="$HEROKU_APP_NAME" >/dev/null 2>&1; then
        print_info "Creating Heroku app: $HEROKU_APP_NAME"
        heroku create "$HEROKU_APP_NAME"
    fi

    # Set environment variables
    if [ -f ".env" ]; then
        print_info "Setting environment variables..."
        while IFS='=' read -r key value; do
            if [[ ! $key =~ ^# ]]; then
                heroku config:set "$key=$value" --app="$HEROKU_APP_NAME"
            fi
        done < .env
    fi

    # Deploy
    print_info "Deploying to Heroku..."
    git push heroku main

    print_success "Application deployed to Heroku"
    print_info "App URL: https://$HEROKU_APP_NAME.herokuapp.com"
}

# Function to deploy to Railway
deploy_railway() {
    print_info "Deploying to Railway..."

    # Check if Railway CLI is installed
    if ! command_exists railway; then
        print_error "Railway CLI is not installed"
        print_info "Install from: https://docs.railway.app/develop/cli"
        exit 1
    fi

    # Create railway.toml if it doesn't exist
    if [ ! -f "railway.toml" ]; then
        print_info "Creating railway.toml..."
        cat > railway.toml << 'EOF'
[build]
builder = "dockerfile"

[deploy]
startCommand = "dart bin/main.dart"
healthcheckPath = "/health"
healthcheckTimeout = 300
restartPolicyType = "ON_FAILURE"
restartPolicyMaxRetries = 10
EOF
    fi

    # Login if not logged in
    if ! railway whoami >/dev/null 2>&1; then
        print_info "Please login to Railway:"
        railway login
    fi

    # Deploy
    print_info "Deploying to Railway..."
    railway deploy

    print_success "Application deployed to Railway"
}

# Main script
print_info "Dart Backend Framework - Deployment Script"
echo ""

# Check if we're in a Dart project
if [ ! -f "pubspec.yaml" ]; then
    print_error "Not in a Dart project directory (pubspec.yaml not found)"
    exit 1
fi

# Parse command line arguments
TARGET=${1:-local}

case $TARGET in
    local)
        deploy_local
        ;;
    docker)
        deploy_docker
        ;;
    heroku)
        deploy_heroku
        ;;
    railway)
        deploy_railway
        ;;
    *)
        print_error "Unknown deployment target: $TARGET"
        echo "Usage: $0 [local|docker|heroku|railway]"
        echo "  local   - Deploy to local systemd service"
        echo "  docker  - Deploy using Docker Compose"
        echo "  heroku  - Deploy to Heroku"
        echo "  railway - Deploy to Railway"
        exit 1
        ;;
esac

print_success "Deployment completed!"