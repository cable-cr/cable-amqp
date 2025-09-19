#!/bin/bash

# GitHub Actions workflow validation script
# This simulates the CI environment locally for testing

set -e

echo "🧪 Validating GitHub Actions workflow locally..."

# Colors for output
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

# Check if required tools are available
echo -e "${YELLOW}Checking dependencies...${NC}"

if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker is required but not installed${NC}"
    exit 1
fi

if ! command -v crystal &> /dev/null; then
    echo -e "${RED}❌ Crystal is required but not installed${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Dependencies available${NC}"

# Set environment variables like in CI
export CABLE_BACKEND_URL="amqp://guest:guest@localhost:5672"
export CABLE_AMQP_MESSAGE_TTL_MS="30000"

echo -e "${YELLOW}Starting LavinMQ service...${NC}"
docker compose up -d lavinmq

# Wait for LavinMQ to be ready (similar to CI)
echo -e "${YELLOW}Waiting for LavinMQ to be ready...${NC}"
timeout 60 bash -c 'until curl -f -u guest:guest http://localhost:16783/api/overview > /dev/null 2>&1; do sleep 1; done'
echo -e "${GREEN}✅ LavinMQ is ready${NC}"

# Simulate CI steps
echo -e "${YELLOW}Installing dependencies...${NC}"
shards install

echo -e "${YELLOW}Checking code formatting...${NC}"
crystal tool format --check

echo -e "${YELLOW}Running linter...${NC}"
if [ -f ./bin/ameba ]; then
    ./bin/ameba
else
    echo "Ameba not found, skipping lint check"
fi

echo -e "${YELLOW}Running AMQP backend specs...${NC}"
crystal spec spec/amqp_backend_spec.cr --verbose

echo -e "${YELLOW}Running Cable integration specs...${NC}"
crystal spec spec/cable-amqp_spec.cr --verbose

echo -e "${YELLOW}Running all specs...${NC}"
crystal spec --verbose

echo -e "${GREEN}🎉 All CI steps completed successfully!${NC}"
echo -e "${YELLOW}Cleaning up...${NC}"
docker compose down

echo -e "${GREEN}✅ GitHub Actions workflow validation complete${NC}"