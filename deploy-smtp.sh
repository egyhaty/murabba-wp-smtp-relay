#!/bin/bash

##############################################
# Murabba WordPress SMTP Deployment Script
#
# - Deploys/refreshes smtp-relay.php mu-plugin
# - Scans all /home/* accounts for WordPress
# - Skips sites with an SMTP plugin active
# - Cleans old smtp-relay backups
#
# Version: 1.3.0
# Author : Karem Elbostany (@egyhaty)
##############################################

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="/var/log/murabba_smtp_deployment_$(date +%Y%m%d_%H%M%S).log"
MU_PLUGIN_SOURCE="${SCRIPT_DIR}/smtp-relay.php"
REPORT_FILE="/root/smtp_deployment_report_$(date +%Y%m%d_%H%M%S).txt"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_message() {
    echo -e "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

has_smtp_plugin() {
    local wp_path=$1

    if command -v wp &>/dev/null; then
        if wp --path="$wp_path" plugin list --field=name --status=active 2>/dev/null | \
           grep -qiE "wp-mail-smtp|post-smtp|easy-wp-smtp|sendgrid|mailgun|smtp-mailer|sendinblue"; then
            return 0
        fi
    else
        local plugin_dir="${wp_path}/wp-content/plugins"
        if [[ -d "$plugin_dir" ]]; then
            if ls -d "$plugin_dir"/*smtp* "$plugin_dir"/*mail* 2>/dev/null | \
               grep -qiE "smtp|mail"; then
                return 0
            fi
        fi
    fi

    return 1
}

if [[ ! -f "$MU_PLUGIN_SOURCE" ]]; then
    log_message "${RED}ERROR: mu-plugin file not found at $MU_PLUGIN_SOURCE${NC}"
    exit 1
fi

log_message "${BLUE}Starting Murabba SMTP Deployment${NC}"
log_message "Log file: $LOG_FILE"

{
    echo "====================================="
    echo "Murabba SMTP Deployment Report"
    echo "Date: $(date)"
    echo "====================================="
    echo ""
} > "$REPORT_FILE"

DEPLOYED_COUNT=0
SKIPPED_COUNT=0
ERROR_COUNT=0
TOTAL_SITES=0

for home_dir in /home/*; do
    if [[ ! -d "$home_dir" ]]; then
        continue
    fi

    user=$(basename "$home_dir")

    if [[ "$user" == "lost+found" ]] || [[ "$user" == "cpanel3-skel" ]]; then
        continue
    fi

    log_message "${BLUE}Processing user: $user${NC}"

    wp_paths=()

    while IFS= read -r wp_config; do
        wp_paths+=("$(dirname "$wp_config")")
    done < <(find "$home_dir" -maxdepth 5 -type f -name "wp-config.php" 2>/dev/null)

    if [[ ${#wp_paths[@]} -eq 0 ]]; then
        log_message "  ✗ No WordPress found for $user"
        continue
    fi

    IFS=$'\n' wp_paths=($(printf "%s\n" "${wp_paths[@]}" | sort -u))
    unset IFS

    for wp_path in "${wp_paths[@]}"; do
        if [[ ! -d "$wp_path" ]]; then
            continue
        fi

        ((TOTAL_SITES++))
        mu_plugins_dir="$wp_path/wp-content/mu-plugins"
        target_plugin="$mu_plugins_dir/smtp-relay.php"

        log_message "  Processing: $wp_path"

        if has_smtp_plugin "$wp_path"; then
            log_message "    ${YELLOW}⊘ SKIPPED: SMTP plugin already active${NC}"
            echo "SKIPPED: $wp_path (has SMTP plugin)" >> "$REPORT_FILE"
            ((SKIPPED_COUNT++))
            continue
        fi

        if [[ ! -d "$mu_plugins_dir" ]]; then
            if ! mkdir -p "$mu_plugins_dir"; then
                log_message "    ${RED}✗ ERROR: Could not create $mu_plugins_dir${NC}"
                echo "ERROR: $wp_path (mkdir failed)" >> "$REPORT_FILE"
                ((ERROR_COUNT++))
                continue
            fi
            log_message "    Created mu-plugins directory"
        fi

        # Remove old backups inside mu-plugins
        find "$mu_plugins_dir" -maxdepth 1 -type f -name "smtp-relay.php.backup_*" -delete 2>/dev/null

        # Backup existing smtp-relay.php (once per run)
        if [[ -f "$target_plugin" ]]; then
            cp "$target_plugin" "${target_plugin}.backup_$(date +%s)" 2>/dev/null || true
        fi

        if cp "$MU_PLUGIN_SOURCE" "$target_plugin" 2>/dev/null; then
            chown "$user:$user" "$target_plugin"
            chmod 644 "$target_plugin"

            log_message "    ${GREEN}✓ DEPLOYED/UPDATED: mu-plugin installed${NC}"
            echo "DEPLOYED: $wp_path" >> "$REPORT_FILE"
            ((DEPLOYED_COUNT++))
        else
            log_message "    ${RED}✗ ERROR: Could not copy mu-plugin${NC}"
            echo "ERROR: $wp_path (copy failed)" >> "$REPORT_FILE"
            ((ERROR_COUNT++))
        fi
    done
done

log_message ""
log_message "${BLUE}====== DEPLOYMENT SUMMARY ======${NC}"
log_message "${BLUE}Total Sites Found: $TOTAL_SITES${NC}"
log_message "${GREEN}Deployed/Updated: $DEPLOYED_COUNT${NC}"
log_message "${YELLOW}Skipped (SMTP plugin): $SKIPPED_COUNT${NC}"
log_message "${RED}Errors: $ERROR_COUNT${NC}"

{
    echo ""
    echo "====== SUMMARY ======"
    echo "Total Sites Found: $TOTAL_SITES"
    echo "Deployed/Updated: $DEPLOYED_COUNT"
    echo "Skipped (SMTP plugin): $SKIPPED_COUNT"
    echo "Errors: $ERROR_COUNT"
} >> "$REPORT_FILE"

log_message ""
log_message "Report saved to: $REPORT_FILE"
log_message "${GREEN}Deployment completed!${NC}"

exit 0

