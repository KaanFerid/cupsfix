#!/usr/bin/env bash
set -euo pipefail

CONF_FILE="/etc/cups/cupsd.conf"
DEFAULT_CONF="/usr/share/cups/cupsd.conf.default"
BACKUP_FILE="/etc/cups/cupsd.conf.bak.$(date +%Y%m%d_%H%M%S)"

# Ensure the script is run with root privileges
if [[ "${EUID}" -ne 0 ]]; then
  echo "Error: Please run this script with sudo or as root." >&2
  exit 1
fi

# Verify that the default CUPS configuration exists before making changes
if [[ ! -f "${DEFAULT_CONF}" ]]; then
  echo "Error: Default configuration file not found at ${DEFAULT_CONF}." >&2
  exit 1
fi

# Back up the existing configuration file if present
if [[ -f "${CONF_FILE}" ]]; then
  echo "Backing up current configuration to ${BACKUP_FILE}..."
  cp -a "${CONF_FILE}" "${BACKUP_FILE}"
fi

# Restore the default CUPS configuration
echo "Restoring default CUPS configuration..."
cp -a "${DEFAULT_CONF}" "${CONF_FILE}"

# Validate the restored configuration file
echo "Validating CUPS configuration..."
cupsd -t

# Restart the CUPS service
echo "Restarting CUPS service..."
systemctl restart cups

if systemctl is-active --quiet cups; then
  echo "Success: CUPS configuration restored and service is active."
  echo "Reminder: Reapply any device-specific printer or access settings if needed."
else
  echo "Error: CUPS service failed to start. Check 'systemctl status cups' for details." >&2
  exit 1
fi
