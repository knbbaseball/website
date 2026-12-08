# Local development and maintenance. No recipe publishes rewritten history.
set positional-arguments
set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

# List available commands (safe default).
@default:
    just --list

# Check local development prerequisites.
bootstrap:
    tools/bootstrap

# Prepare the local site.
setup:
    tools/setup

# Preview the website locally.
server:
    tools/server

# Build the site using the configured Hugo version.
build:
    hugo -s site

# Run every regression suite; stop on failure.
test:
    bash tests/optimize-images.sh
    bash tests/compact-git-history.sh
    bash tests/verify-compact-git-history.sh
    bash tests/audit-compact-git-history.sh

# Read-only inspection of tracked JPEGs.
image-audit:
    tools/optimize-images --dry-run

# Compress images in place, preserving originals at a new external path.
image-optimize backup:
    tools/optimize-images --apply --backup-dir "$1"

# Read-only analysis of an image-only optimization commit.
history-plan commit:
    tools/compact-git-history --commit "$1" --dry-run

# Validate the mirror and prerequisites before rewriting.
history-pre backup output commit:
    tools/verify-compact-git-history pre "$@"

# Prepare an isolated clone; never push.
history-compact commit backup output:
    tools/compact-git-history --commit "$1" --apply --backup "$2" --output "$3"

# Verify the isolated clone and production Hugo build.
history-post backup output:
    tools/verify-compact-git-history post "$@"

# Inspect surviving originals and advertised remote refs.
history-audit backup output commit:
    tools/audit-compact-git-history "$@"

# Include every surviving blob and historical path.
history-audit-details backup output commit:
    tools/audit-compact-git-history "$@" --details

# Include GitHub rules and PR checks (requires authenticated gh).
history-audit-github backup output commit:
    tools/audit-compact-git-history "$@" --github
