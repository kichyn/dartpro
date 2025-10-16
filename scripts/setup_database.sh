#!/bin/bash

# Database Setup Script for Dart Backend Framework
# This script helps set up and initialize databases for the framework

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

# Function to setup PostgreSQL
setup_postgresql() {
    print_info "Setting up PostgreSQL database..."

    if ! command_exists psql; then
        print_error "PostgreSQL client (psql) is not installed"
        print_info "Please install PostgreSQL and try again"
        exit 1
    fi

    # Get database configuration from environment or use defaults
    DB_HOST=${DB_HOST:-localhost}
    DB_PORT=${DB_PORT:-5432}
    DB_NAME=${DB_NAME:-myapp}
    DB_USER=${DB_USER:-postgres}
    DB_PASSWORD=${DB_PASSWORD:-password}

    print_info "Database: $DB_NAME"
    print_info "Host: $DB_HOST:$DB_PORT"
    print_info "User: $DB_USER"

    # Create database if it doesn't exist
    if PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -lqt | cut -d \| -f 1 | grep -qw $DB_NAME; then
        print_warning "Database '$DB_NAME' already exists"
    else
        print_info "Creating database '$DB_NAME'..."
        PGPASSWORD=$DB_PASSWORD createdb -h $DB_HOST -p $DB_PORT -U $DB_USER $DB_NAME
        print_success "Database '$DB_NAME' created"
    fi

    # Run migrations if migration files exist
    if [ -d "lib/migrations" ] && [ "$(ls -A lib/migrations)" ]; then
        print_info "Running database migrations..."
        dart run bin/dart_backend_cli.dart migrate
        print_success "Migrations completed"
    else
        print_info "No migration files found. Creating initial users table..."

        # Create basic users table
        PGPASSWORD=$DB_PASSWORD psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME << 'EOF'
CREATE TABLE IF NOT EXISTS users (
    id VARCHAR(255) PRIMARY KEY,
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    name VARCHAR(255),
    data JSONB DEFAULT '{}',
    roles TEXT[] DEFAULT '{}',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_created_at ON users(created_at);
EOF
        print_success "Users table created"
    fi
}

# Function to setup MySQL
setup_mysql() {
    print_info "Setting up MySQL database..."

    if ! command_exists mysql; then
        print_error "MySQL client is not installed"
        print_info "Please install MySQL and try again"
        exit 1
    fi

    # Get database configuration from environment or use defaults
    DB_HOST=${DB_HOST:-localhost}
    DB_PORT=${DB_PORT:-3306}
    DB_NAME=${DB_NAME:-myapp}
    DB_USER=${DB_USER:-root}
    DB_PASSWORD=${DB_PASSWORD:-password}

    print_info "Database: $DB_NAME"
    print_info "Host: $DB_HOST:$DB_PORT"
    print_info "User: $DB_USER"

    # Create database if it doesn't exist
    mysql -h $DB_HOST -P $DB_PORT -u $DB_USER -p$DB_PASSWORD -e "CREATE DATABASE IF NOT EXISTS $DB_NAME;" 2>/dev/null
    if [ $? -eq 0 ]; then
        print_success "Database '$DB_NAME' created or already exists"
    else
        print_error "Failed to create database. Please check your MySQL credentials."
        exit 1
    fi

    # Create users table
    mysql -h $DB_HOST -P $DB_PORT -u $DB_USER -p$DB_PASSWORD $DB_NAME << 'EOF'
CREATE TABLE IF NOT EXISTS users (
    id VARCHAR(255) PRIMARY KEY,
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    name VARCHAR(255),
    data JSON,
    roles JSON,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_email (email),
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
EOF
    print_success "Users table created"
}

# Function to setup SQLite
setup_sqlite() {
    print_info "Setting up SQLite database..."

    DB_FILE=${DB_FILE:-database.db}

    print_info "Database file: $DB_FILE"

    # Create database file if it doesn't exist
    if [ ! -f "$DB_FILE" ]; then
        touch "$DB_FILE"
        print_success "Database file '$DB_FILE' created"
    else
        print_warning "Database file '$DB_FILE' already exists"
    fi

    # Create users table using sqlite3 command
    if command_exists sqlite3; then
        sqlite3 "$DB_FILE" << 'EOF'
CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    email TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    name TEXT,
    data TEXT DEFAULT '{}',
    roles TEXT DEFAULT '[]',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_created_at ON users(created_at);
EOF
        print_success "Users table created"
    else
        print_warning "sqlite3 command not found. Please ensure SQLite is installed."
        print_info "You can create the database manually or install SQLite CLI."
    fi
}

# Function to setup MongoDB
setup_mongodb() {
    print_info "Setting up MongoDB database..."

    if ! command_exists mongosh && ! command_exists mongo; then
        print_error "MongoDB client (mongosh or mongo) is not installed"
        print_info "Please install MongoDB and try again"
        exit 1
    fi

    # Get database configuration from environment or use defaults
    DB_HOST=${DB_HOST:-localhost}
    DB_PORT=${DB_PORT:-27017}
    DB_NAME=${DB_NAME:-myapp}
    DB_USER=${DB_USER:-}
    DB_PASSWORD=${DB_PASSWORD:-}

    print_info "Database: $DB_NAME"
    print_info "Host: $DB_HOST:$DB_PORT"

    # Try to connect and create database
    if [ -n "$DB_USER" ] && [ -n "$DB_PASSWORD" ]; then
        CONNECTION_STRING="mongodb://$DB_USER:$DB_PASSWORD@$DB_HOST:$DB_PORT/$DB_NAME"
    else
        CONNECTION_STRING="mongodb://$DB_HOST:$DB_PORT/$DB_NAME"
    fi

    # Use mongosh if available, otherwise mongo
    if command_exists mongosh; then
        CLIENT_CMD="mongosh"
    else
        CLIENT_CMD="mongo"
    fi

    # Test connection and create database
    if $CLIENT_CMD "$CONNECTION_STRING" --eval "db.runCommand({ping: 1})" >/dev/null 2>&1; then
        print_success "Connected to MongoDB database '$DB_NAME'"

        # Create users collection with indexes
        $CLIENT_CMD "$CONNECTION_STRING" << 'EOF'
db.users.createIndex({ "email": 1 }, { unique: true });
db.users.createIndex({ "created_at": 1 });
EOF
        print_success "Users collection and indexes created"
    else
        print_error "Failed to connect to MongoDB. Please check your connection settings."
        exit 1
    fi
}

# Main script
print_info "Dart Backend Framework - Database Setup"
echo ""

# Load environment variables if .env file exists
if [ -f ".env" ]; then
    print_info "Loading environment variables from .env file..."
    export $(grep -v '^#' .env | xargs)
fi

# Determine database type
DB_TYPE=${DB_TYPE:-postgresql}

case $DB_TYPE in
    postgresql|postgres)
        setup_postgresql
        ;;
    mysql|mariadb)
        setup_mysql
        ;;
    sqlite)
        setup_sqlite
        ;;
    mongodb|mongo)
        setup_mongodb
        ;;
    *)
        print_error "Unsupported database type: $DB_TYPE"
        print_info "Supported types: postgresql, mysql, sqlite, mongodb"
        exit 1
        ;;
esac

print_success "Database setup completed!"
echo ""
print_info "You can now run your application:"
echo "  dart run"
echo ""
print_info "Or use the CLI to manage your database:"
echo "  dart run bin/dart_backend_cli.dart migrate"
echo "  dart run bin/dart_backend_cli.dart serve"