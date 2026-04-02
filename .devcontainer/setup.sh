#!/bin/bash
set -e

echo "Installing Salesforce CLI..."
npm install -g @salesforce/cli
sf --version

echo "Verifying Python..."
python --version

echo "Verifying Node..."
node --version

echo "Installing Chromium via Playwright..."
npx playwright install --with-deps chromium

echo "Loading environment variables from .env.local..."
if [ -f "${WORKSPACE_ROOT}/.env.local" ]; then
  set -a
  source "${WORKSPACE_ROOT}/.env.local"
  set +a
  echo ".env.local loaded."
else
  echo ".env.local not found. Skipping."
fi

echo "Setup completed successfully!"