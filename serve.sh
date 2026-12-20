#!/bin/bash

REQUIRED_PAGEFIND_VERSION="1.5.2"
PAGEFIND_PYTHON="python3"

if [ -x ".venv/bin/python" ]; then
    PAGEFIND_PYTHON=".venv/bin/python"
elif [ -x "venv/bin/python" ]; then
    PAGEFIND_PYTHON="venv/bin/python"
fi

PAGEFIND_VERSION=$("$PAGEFIND_PYTHON" -m pagefind --version 2>/dev/null | awk '{print $2}')

# Check if the Pagefind CLI can generate the component assets used by nav search.
if [ "$PAGEFIND_VERSION" != "$REQUIRED_PAGEFIND_VERSION" ]; then
    if [ -n "$PAGEFIND_VERSION" ]; then
        echo "Pagefind CLI $REQUIRED_PAGEFIND_VERSION is required, but $PAGEFIND_PYTHON -m pagefind reports $PAGEFIND_VERSION."
    else
        echo "Pagefind CLI $REQUIRED_PAGEFIND_VERSION is required, but could not be run with $PAGEFIND_PYTHON."
    fi
    echo "Install the Python package and matching CLI binary:"
    echo "$PAGEFIND_PYTHON -m pip install \"pagefind[extended]==$REQUIRED_PAGEFIND_VERSION\" \"pagefind-bin-extended==$REQUIRED_PAGEFIND_VERSION\""
    exit 1
fi

echo "Cleaning old Pagefind index..."
rm -rf _site/_pagefind

echo "Building Jekyll site and indexing with Pagefind..."
bundle exec jekyll build --drafts --future --incremental && "$PAGEFIND_PYTHON" -m pagefind

echo "Starting Jekyll server..."
bundle exec jekyll serve --drafts --incremental --verbose --profile --future --skip-initial-build
