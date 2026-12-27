# Read JSON input passed by Wazuh Active Response
$INPUT_JSON = [Console]::In.ReadLine() | ConvertFrom-Json

# May fail if the extra_args is not supplied, ig we'll just be a little cautious here!
$ACTION = [string]$INPUT_JSON.parameters.extra_args[0]

# Replace with your Wazuh Manager IP
$WAZUH_IP = "100.65.2.58"

if ($ACTION -eq "add") {
    # Block all inbound/outbound traffic by default
    Set-NetFirewallProfile -Profile Domain,Public,Private -DefaultInboundAction Block -DefaultOutboundAction Block 
    # Allow communication with Wazuh Manager so you don't lose control
    New-NetFirewallRule -DisplayName "Wazuh-Isolation-Allow-Manager" -Direction Outbound -RemoteAddress $WAZUH_IP -Action Allow -Protocol Any | Out-Null
}
elseif ($ACTION -eq "delete") {
    # Restore default firewall behavior
    Set-NetFirewallProfile -Profile Domain,Public,Private -DefaultInboundAction Block -DefaultOutboundAction Allow 
    Remove-NetFirewallRule -DisplayName "Wazuh-Isolation-Allow-Manager" -ErrorAction SilentlyContinue 
}