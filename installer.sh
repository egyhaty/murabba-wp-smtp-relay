#!/bin/bash

##############################################
# Murabba WP SMTP Relay - Installer
#
# - Creates /root/murabba-smtp
# - Installs smtp-relay.php mu-plugin template
# - Installs deploy-smtp.sh
# - Adds daily cron at 03:00
#
# Author : Karem Elbostany (@egyhaty)
# Repo   : https://github.com/egyhaty/murabba-wp-smtp-relay
##############################################

set -e

BASE_DIR="/root/murabba-smtp"
MU_PLUGIN_FILE="${BASE_DIR}/smtp-relay.php"
DEPLOY_SCRIPT="${BASE_DIR}/deploy-smtp.sh"

echo "=== Murabba WP SMTP Relay Installer ==="

mkdir -p "$BASE_DIR"

# Copy files from current directory (repo) to /root/murabba-smtp
cp "$(dirname "$0")/smtp-relay.php" "$MU_PLUGIN_FILE"
cp "$(dirname "$0")/deploy-smtp.sh" "$DEPLOY_SCRIPT"

chmod 644 "$MU_PLUGIN_FILE"
chmod +x "$DEPLOY_SCRIPT"

# Add cron
CRON_LINE="0 3 * * * /bin/bash ${DEPLOY_SCRIPT} >/dev/null 2>&1"

( crontab -l 2>/dev/null | grep -F "$DEPLOY_SCRIPT" >/dev/null ) || (
    crontab -l 2>/dev/null
    echo "$CRON_LINE"
) | crontab -

echo "Base directory : $BASE_DIR"
echo "mu-plugin      : $MU_PLUGIN_FILE"
echo "deploy script  : $DEPLOY_SCRIPT"
echo "Cron job       : daily at 03:00"
echo "You can now run: bash ${DEPLOY_SCRIPT}"

