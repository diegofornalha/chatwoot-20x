#!/bin/bash
# Chatwoot Multi-Environment Deployment Script

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
K8S_DIR="$PROJECT_ROOT/k8s"

# Functions
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

usage() {
    cat <<EOF
Usage: $0 [ENVIRONMENT] [ACTION] [OPTIONS]

ENVIRONMENTS:
  preview     Deploy to preview/staging environment
  production  Deploy to production environment

ACTIONS:
  deploy      Deploy the application
  rollback    Rollback to previous version
  status      Show deployment status
  logs        Show application logs
  shell       Open shell in pod

OPTIONS:
  --tag TAG           Docker image tag (default: latest for preview, stable for production)
  --no-build          Skip Docker build
  --dry-run           Show what would be deployed without applying
  --force             Force deployment even with uncommitted changes

Examples:
  $0 preview deploy --tag feature-123
  $0 production deploy --tag v4.7.0
  $0 preview status
  $0 production rollback
EOF
    exit 1
}

# Check prerequisites
check_requirements() {
    print_info "Checking requirements..."

    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed"
        exit 1
    fi

    # Check cluster connection
    if ! kubectl cluster-info &> /dev/null; then
        print_error "Cannot connect to Kubernetes cluster"
        exit 1
    fi

    # Check Docker
    if [ "$NO_BUILD" != "true" ] && ! command -v docker &> /dev/null; then
        print_error "Docker is not installed"
        exit 1
    fi

    # Check for uncommitted changes
    if [ "$FORCE" != "true" ] && [ -n "$(git status --porcelain)" ]; then
        print_warn "You have uncommitted changes"
        read -p "Continue anyway? (y/N) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
}

# Build Docker image
build_image() {
    local TAG=$1

    if [ "$NO_BUILD" == "true" ]; then
        print_info "Skipping Docker build (--no-build specified)"
        return
    fi

    print_info "Building Docker image with tag: $TAG"

    cd "$PROJECT_ROOT"
    docker build -t chatwoot:$TAG -f docker/Dockerfile .

    # For K3s, import image directly
    print_info "Importing image to K3s..."
    docker save chatwoot:$TAG | sudo k3s ctr images import -
}

# Deploy to environment
deploy_environment() {
    local ENV=$1
    local TAG=$2
    local NAMESPACE="chatwoot-${ENV}"

    print_info "Deploying to $ENV environment with tag $TAG"

    # Create namespace if it doesn't exist
    kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -

    # Apply base + environment overlay using kustomize
    cd "$K8S_DIR/environments/$ENV"

    # Update image tag in kustomization
    if [ -n "$TAG" ]; then
        sed -i "s/newTag: .*/newTag: $TAG/" kustomization.yaml
    fi

    # Build and apply with kustomize
    if [ "$DRY_RUN" == "true" ]; then
        print_info "Dry run - showing what would be deployed:"
        kubectl kustomize . | kubectl diff -f - || true
    else
        kubectl kustomize . | kubectl apply -f -

        # Wait for rollout
        print_info "Waiting for deployment rollout..."
        kubectl rollout status deployment/chatwoot-web -n $NAMESPACE --timeout=5m
        kubectl rollout status deployment/chatwoot-worker -n $NAMESPACE --timeout=5m
    fi
}

# Show deployment status
show_status() {
    local ENV=$1
    local NAMESPACE="chatwoot-${ENV}"

    print_info "Status for $ENV environment:"

    echo -e "\n${GREEN}Deployments:${NC}"
    kubectl get deployments -n $NAMESPACE

    echo -e "\n${GREEN}Pods:${NC}"
    kubectl get pods -n $NAMESPACE

    echo -e "\n${GREEN}Services:${NC}"
    kubectl get services -n $NAMESPACE

    echo -e "\n${GREEN}Ingress:${NC}"
    kubectl get ingress -n $NAMESPACE

    # Show URL
    local INGRESS=$(kubectl get ingress -n $NAMESPACE -o jsonpath='{.items[0].spec.rules[0].host}')
    if [ -n "$INGRESS" ]; then
        echo -e "\n${GREEN}Application URL:${NC} https://$INGRESS"
    fi
}

# Rollback deployment
rollback_deployment() {
    local ENV=$1
    local NAMESPACE="chatwoot-${ENV}"

    print_warn "Rolling back deployment in $ENV environment..."

    kubectl rollout undo deployment/chatwoot-web -n $NAMESPACE
    kubectl rollout undo deployment/chatwoot-worker -n $NAMESPACE

    # Wait for rollout
    kubectl rollout status deployment/chatwoot-web -n $NAMESPACE
    kubectl rollout status deployment/chatwoot-worker -n $NAMESPACE

    print_info "Rollback completed"
}

# Show logs
show_logs() {
    local ENV=$1
    local NAMESPACE="chatwoot-${ENV}"

    print_info "Showing logs for $ENV environment (Ctrl+C to exit):"
    kubectl logs -f -l app=chatwoot -n $NAMESPACE --tail=100
}

# Open shell in pod
open_shell() {
    local ENV=$1
    local NAMESPACE="chatwoot-${ENV}"

    # Get first pod
    POD=$(kubectl get pods -n $NAMESPACE -l app=chatwoot-web -o jsonpath='{.items[0].metadata.name}')

    if [ -z "$POD" ]; then
        print_error "No pods found in $ENV environment"
        exit 1
    fi

    print_info "Opening shell in pod $POD"
    kubectl exec -it $POD -n $NAMESPACE -- /bin/bash
}

# Main script
main() {
    # Parse arguments
    if [ $# -lt 2 ]; then
        usage
    fi

    ENVIRONMENT=$1
    ACTION=$2
    shift 2

    # Default values
    NO_BUILD=false
    DRY_RUN=false
    FORCE=false
    TAG=""

    # Parse options
    while [[ $# -gt 0 ]]; do
        case $1 in
            --tag)
                TAG="$2"
                shift 2
                ;;
            --no-build)
                NO_BUILD=true
                shift
                ;;
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            --force)
                FORCE=true
                shift
                ;;
            *)
                print_error "Unknown option: $1"
                usage
                ;;
        esac
    done

    # Validate environment
    case $ENVIRONMENT in
        preview|staging)
            ENVIRONMENT="preview"
            [ -z "$TAG" ] && TAG="preview-$(git rev-parse --short HEAD)"
            ;;
        production|prod)
            ENVIRONMENT="production"
            [ -z "$TAG" ] && TAG="$(git describe --tags --abbrev=0 2>/dev/null || echo 'v4.7.0')"
            ;;
        *)
            print_error "Invalid environment: $ENVIRONMENT"
            usage
            ;;
    esac

    # Check requirements
    check_requirements

    # Execute action
    case $ACTION in
        deploy)
            build_image "$TAG"
            deploy_environment "$ENVIRONMENT" "$TAG"
            show_status "$ENVIRONMENT"
            ;;
        rollback)
            rollback_deployment "$ENVIRONMENT"
            ;;
        status)
            show_status "$ENVIRONMENT"
            ;;
        logs)
            show_logs "$ENVIRONMENT"
            ;;
        shell)
            open_shell "$ENVIRONMENT"
            ;;
        *)
            print_error "Invalid action: $ACTION"
            usage
            ;;
    esac

    print_info "Operation completed successfully!"
}

# Run main function
main "$@"