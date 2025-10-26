#!/bin/bash

# ---------------------------
# Color codes
# ---------------------------
ESC="\033["
RESET="${ESC}0m"
RED="${ESC}31m"
GREEN="${ESC}32m"
YELLOW="${ESC}33m"
BLUE="${ESC}34m"
PURPLE="${ESC}35m"
RED_ON_YELLOW="${ESC}31;43m"

# Utility: choose color based on label (heuristics)
# ---------------------------
get_color_for_label() {
  # $1 = label (string)
  local label="$1"
  label_lower="$(echo "$label" | tr '[:upper:]' '[:lower:]')"

  # Highest severity (fix ASAP) -> red on yellow
  if [[ "$label_lower" =~ sudo ]] ||
     [[ "$label_lower" =~ "kernel version" ]] ||
     [[ "$label_lower" =~ "last boot" && "$label_lower" =~ "since" ]] ||
     [[ "$label_lower" =~ "uid" && "$label_lower" =~ "0" ]]; then
    printf "%s" "$RED_ON_YELLOW"
    return
  fi

  # Potentially exploitable -> red only
  if [[ "$label_lower" =~ bash ]] ||
     [[ "$label_lower" =~ shell ]] ||
     [[ "$label_lower" =~ "suid" ]] ||
     [[ "$label_lower" =~ "setuid" ]] ||
     [[ "$label_lower" =~ "sensitive" ]] ||
     [[ "$label_lower" =~ "path variable" ]] ||
     [[ "$label_lower" =~ "environment variables" ]]; then
    printf "%s" "$RED"
    return
  fi

  # Suspicious / unclear -> yellow
  if [[ "$label_lower" =~ ip ]] ||
     [[ "$label_lower" =~ uptime ]] ||
     [[ "$label_lower" =~ "disk usage" ]] ||
     [[ "$label_lower" =~ memory ]] ||
     [[ "$label_lower" =~ domain ]] ||
     [[ "$label_lower" =~ "last boot" ]]; then
    printf "%s" "$YELLOW"
    return
  fi

  # Purple for buzzwords (Username, Hostname, /etc, HOME, PWD)
  if [[ "$label_lower" =~ user ]] ||
     [[ "$label_lower" =~ username ]] ||
     [[ "$label_lower" =~ hostname ]] ||
     [[ "$label_lower" =~ "/etc" ]] ||
     [[ "$label_lower" =~ home ]] ||
     [[ "$label_lower" =~ pwd ]] ||
     [[ "$label_lower" =~ hostname ]] ||
     [[ "$label_lower" =~ "fully qualified" ]]; then
    printf "%s" "$PURPLE"
    return
  fi

  # Blue for generic unique info
  if [[ "$label_lower" =~ ip ]] ||
     [[ "$label_lower" =~ domain ]] ||
     [[ "$label_lower" =~ "fully qualified" ]] ||
     [[ "$label_lower" =~ "addresses" ]]; then
    printf "%s" "$BLUE"
    return
  fi

  # Default safe -> green
  printf "%s" "$GREEN"
}

# Utility to print a label + value pair with chosen colors
# Usage: colored_kv "Label:" "Value"
colored_kv() {
  local label="$1"
  local value="$2"

  # Determine color for label and value (we color label and/or value differently in some cases)
  local label_color
  label_color="$(get_color_for_label "$label")"

  # For certain sensitive labels, color the value with RED_ON_YELLOW as well
  if [[ "$label" =~ Sudo ]] || [[ "$label" =~ "Kernel Version" ]] || [[ "$label" =~ "UID" ]]; then
    printf "%b%-28s%b %b%s%b\n" \
      "$PURPLE" "$label" "$RESET" \
      "$RED_ON_YELLOW" "$value" "$RESET"
    return
  fi

  # For buzzwords make label purple but value colored by severity if necessary
  if [[ "$label" =~ User ]] || [[ "$label" =~ Hostname ]] || [[ "$label" =~ PWD ]] || [[ "$label" =~ HOME ]] || [[ "$label" =~ /etc ]]; then
    printf "%b%-28s%b %b%s%b\n" \
      "$PURPLE" "$label" "$RESET" \
      "$PURPLE" "$value" "$RESET"
    return
  fi

  # Default behavior: label colored (purple for special keywords else label_color), value green/blue/yellow/red as per heuristics
  # We'll color the value based on a looser check: if value contains 'root' -> red_on_yellow
  if echo "$value" | grep -qi "root"; then
    printf "%b%-28s%b %b%s%b\n" \
      "$label_color" "$label" "$RESET" \
      "$RED" "$value" "$RESET"
    return
  fi

  # If value looks like an IP, mark it blue (generic unique)
  if echo "$value" | grep -Eq '([0-9]{1,3}\.){3}[0-9]{1,3}'; then
    printf "%b%-28s%b %b%s%b\n" \
      "$label_color" "$label" "$RESET" \
      "$BLUE" "$value" "$RESET"
    return
  fi

  # Otherwise print label with label_color and value green (safe) by default
  printf "%b%-28s%b %b%s%b\n" \
    "$label_color" "$label" "$RESET" \
    "$GREEN" "$value" "$RESET"
}

# ---------------------------
# Printing the Title Banner for the Project
# ---------------------------
print_title_banner() {
	echo "+===================================================================================+"
	echo "|+---------------------------------------------------------------------------------+|"
	echo "||   _  _______ ____  _   _ _____ _          _    ____   ____ _____ _   _ _____    ||"
	echo "||  | |/ / ____|  _ \| \ | | ____| |        / \  / ___| / ___| ____| \ | |_   _|   ||"
	echo "||  | ' /|  _| | |_) |  \| |  _| | |       / _ \ \___ \| |   |  _| |  \| | | |     ||"
	echo "||  | . \| |___|  _ <| |\  | |___| |___   / ___ \ ___) | |___| |___| |\  | | |     ||"
	echo "||  |_|\_\_____|_| \_\_| \_|_____|_____| /_/   \_\____/ \____|_____|_| \_| |_|     ||"
	echo "||                                                                                 ||"
	echo "|+---------------------------------------------------------------------------------+|"
	echo "|+---------------------------------------------------------------------------------+|"
	echo "||               Kernel Ascent - Ascend to Root, descend to Boot.                  ||"
	echo "|+---------------------------------------------------------------------------------+|"
	echo "+===================================================================================+"
}

# ---------------------------
# Printing the Heading Banner for each Heading
# ---------------------------
print_heading() {
	local title="$1"
	local total_width=85
	local dash_count=$(( total_width - 2 ))
	local title_len=${#title}

	if (( title_len + 4 > dash_count )); then
	dash_count=$(( title_len + 4 ))
	total_width=$(( dash_count + 2 ))
	fi

	echo -n '+'; printf '%0.s-' $(seq 1 "$dash_count"); echo '+'
	local pad_left pad_right
	pad_left=$(( (dash_count - title_len) / 2 ))
	pad_right=$(( dash_count - title_len - pad_left ))
	# Heading printed in blue (generic)
	printf "|%*s%b%s%b%*s|\n" "$pad_left" "" "$BLUE" "$title" "$RESET" "$pad_right" ""
	echo -n '+'; printf '%0.s-' $(seq 1 "$dash_count"); echo '+'
}

# ---------------------------
# A Function to print some basic System information (colored)
# ---------------------------
print_basic_system_info() {
	print_heading "GET BASIC INFORMATION"

	# User id and current user
	colored_kv "User ID (id):" "$(id)"
	colored_kv "Current User (whoami):" "$(whoami)"

	# Hostnames
	colored_kv "Hostname:" "$(hostname)"
	colored_kv "Fully Qualified Hostname:" "$(hostname -f 2>/dev/null || echo "N/A")"
	colored_kv "Domain Name:" "$(dnsdomainname 2>/dev/null || echo "N/A")"

	# IP addresses (print each on its own colored line)
	echo
	local ips
	ips=$(ip a | awk '/inet / && $2 !~ /^127/ { print $2 }')
	if [[ -n "$ips" ]]; then
	  colored_kv "IP Addresses:" ""
	  while IFS= read -r ipaddr; do
	    # print IP lines as blue generic unique info
	    printf "  %b- %s%b\n" "$BLUE" "$ipaddr" "$RESET"
	  done <<< "$ips"
	else
	  colored_kv "IP Addresses:" "None found"
	fi

	echo "+-----------------------------------------------------------------------------------+"

	# Kernel and system info (kernel version considered high risk/potential vector)
	colored_kv "Kernel Name:" "$(uname -s)"
	colored_kv "Kernel Version:" "$(uname -r)"
	colored_kv "Architecture:" "$(uname -m)"

    local distro_file="/etc/os-release"
    if [[ -f "$distro_file" ]]; then
        local pretty_name version version_id codename id_like
        pretty_name=$(grep -E '^PRETTY_NAME=' "$distro_file" | cut -d= -f2- | tr -d '"')
        version=$(grep -E '^VERSION=' "$distro_file" | cut -d= -f2- | tr -d '"')
        version_id=$(grep -E '^VERSION_ID=' "$distro_file" | cut -d= -f2- | tr -d '"')
        codename=$(grep -E '^VERSION_CODENAME=' "$distro_file" | cut -d= -f2- | tr -d '"')
        id_like=$(grep -E '^ID_LIKE=' "$distro_file" | cut -d= -f2- | tr -d '"')

        colored_kv "Distribution:" "${pretty_name:-Unknown}"
        colored_kv "Version:" "${version:-${version_id:-Unknown}}"
        colored_kv "Codename:" "${codename:-N/A}"
        colored_kv "ID Like:" "${id_like:-N/A}"
    else
        colored_kv "Distribution:" "Unknown (no /etc/os-release found)"
    fi

	# Operating System - try a best-effort read; /etc/*release flagged purple (buzzword)
	local os_info
	os_info="$(uname -o 2>/dev/null || (lsb_release -d 2>/dev/null | cut -f2-) || (cat /etc/*release 2>/dev/null | head -n1) || echo "Unknown")"
	colored_kv "Operating System:" "$os_info"

	echo "+-----------------------------------------------------------------------------------+"

	# Sudo Version - high severity (flag for urgent attention)
	local sudo_v
	if command -v sudo >/dev/null 2>&1; then
	  sudo_v="$(sudo --version 2>/dev/null | head -n1 || echo "sudo present")"
	else
	  sudo_v="Not installed"
	fi
	colored_kv "Sudo Version:" "$sudo_v"

	# Bash / shell info
	colored_kv "Bash Version:" "$BASH_VERSION"
	colored_kv "Shell:" "$SHELL"
	colored_kv "Terminal:" "$TERM"

	# Enumerate login-capable users
	echo "+-----------------------------------------------------------------------------------+"
	colored_kv "Enumerating Login-Capable Users:" ""

	local login_users
	login_users=$(awk -F: '!($7 ~ /(\/false$|\/nologin$)/) {print $1}' /etc/passwd | sort -u)
	if [[ -n "$login_users" ]]; then
	  printf "  %b[+] Users with valid login shells (from /etc/passwd):%b\n" "$YELLOW" "$RESET"
	  echo "$login_users" | while IFS= read -r user; do
	    printf "    %b- %s%b\n" "$PURPLE" "$user" "$RESET"
	  done
	else
	  printf "  %b[!] No login-capable users found in /etc/passwd%b\n" "$RED" "$RESET"
	fi
	local home_users
	home_users=$(ls /home 2>/dev/null | sort -u)
	if [[ -n "$home_users" ]]; then
	  printf "  %b[+] Home directories detected (cross-check):%b\n" "$YELLOW" "$RESET"
	  echo "$home_users" | while IFS= read -r huser; do
	    printf "    %b- %s%b\n" "$BLUE" "$huser" "$RESET"
	  done
	else
	  printf "  %b[!] No user home directories found in /home%b\n" "$GREEN" "$RESET"
	fi

	echo "+-----------------------------------------------------------------------------------+"

	# Uptime and last boot
	colored_kv "Uptime:" "$(uptime -p)"
	colored_kv "Last Boot:" "$(who -b | awk '{print $3, $4}')"
	colored_kv "Current Date:" "$(date)"

	echo "+-----------------------------------------------------------------------------------+"

	# Memory
	colored_kv "Memory Info (in MB):" ""
	free -m | awk 'NR==1{printf "  %s\n",$0} NR==2{printf "  %s\n",$0}'

	echo "+-----------------------------------------------------------------------------------+"

	# Disk
	colored_kv "Disk Usage (/):" ""
	df -h / | awk 'NR==1{printf "  %s\n",$0} NR==2{printf "  %s\n",$0}'

	echo "+-----------------------------------------------------------------------------------+"

	# Environment variables & paths (some are potential vectors: PATH, HOME, PWD)
	colored_kv "Environment Variables:" ""
	colored_kv "Current Directory (PWD):" "$PWD"
	colored_kv "Home Directory (HOME):" "$HOME"
	colored_kv "Shell (SHELL):" "$SHELL"
	colored_kv "Terminal (TERM):" "$TERM"
	colored_kv "PATH Variable:" "$PATH"

	echo "====================================================================================="
}

# ---------------------------
# Check for SUID, SGID, and Capabilities
# ---------------------------
check_privileged_binaries() {
    print_heading "CHECKING SUID, SGID, AND FILE CAPABILITIES"
    printf "%b[+] Searching for SUID binaries in the system%b\n" "$RED" "$RESET"
    local suid_bins
    suid_bins=$(find / -xdev -perm -u=s -type f -ls 2>/dev/null)
    if [[ -n "$suid_bins" ]]; then
        echo "$suid_bins" | while IFS= read -r bin; do
            printf "  %b%s%b\n" "$YELLOW" "$bin" "$RESET"
        done
    else
        printf "%b[!] No SUID binaries found in the system%b\n" "$GREEN" "$RESET"
    fi
    printf "\n%b[+] Searching for SGID binaries in the system%b\n" "$RED" "$RESET"
    local sgid_bins
    sgid_bins=$(find / -xdev -perm -g=s -type f -ls 2>/dev/null)
    if [[ -n "$sgid_bins" ]]; then
        echo "$sgid_bins" | while IFS= read -r bin; do
            printf "  %b%s%b\n" "$BLUE" "$bin" "$RESET"
        done
    else
        printf "%b[!] No SGID binaries found in the system%b\n" "$GREEN" "$RESET"
    fi
    printf "\n%b[+] Searching for binaries with capabilities in the system%b\n" "$RED" "$RESET"
    if command -v getcap >/dev/null 2>&1; then
        local caps
        caps=$(getcap -r / 2>/dev/null)
        if [[ -n "$caps" ]]; then
            echo "$caps" | while IFS= read -r line; do
                printf "  %b%s%b\n" "$PURPLE" "$line" "$RESET"
            done
        else
            printf "%b[!] No file capabilities found%b\n" "$GREEN" "$RESET"
        fi
    else
        printf "%b[!] getcap command not found%b\n" "$YELLOW" "$RESET"
    fi
    echo "====================================================================================="
}

# ---------------------------
# Check for abnormal file ownership or permissions
# ---------------------------
check_abnormal_permissions() {
    print_heading "CHECKING FOR ABNORMAL FILE OWNERSHIP AND PERMISSIONS (FAST MODE)"
    local current_user=$(whoami)
    local dirs=( /etc /usr /bin /sbin /usr/local /opt /home /var /root )
    printf "[+] Scanning system for anomalies related to '%s'...\n" "$current_user"

    # 1. Files/Dirs owned by current user (unexpected ownership)
    printf "%b%s%b\n" "$RED" "[1] Files/Directories owned by '${current_user}':" "$RESET"
    for dir in "${dirs[@]}"; do
        [[ -d "$dir" ]] || continue
        find "$dir" -xdev -user "$current_user" -printf "%m %u:%g %p\n" 2>/dev/null
    done | sort -u || printf "%b[!] None found.%b\n" "$GREEN" "$RESET"

    # 2. Writable files/directories (potential abuse targets)
    printf "%b%s%b\n" "$RED" "[2] Writable files or directories (user/group/other):" "$RESET"
    find "${dirs[@]}" -xdev -perm /002 -printf "%m %u:%g %p\n" 2>/dev/null | sort -u || \
        printf "%b[!] None found.%b\n" "$GREEN" "$RESET"

    printf "%b%s%b\n" "$BLUE" "[4] Summary:" "$RESET"
    echo "   → Ownership issues: files owned by '$current_user' in system paths"
    echo "   → Writable: world or group writable files"
    echo "   → Readable: files world-readable (possible info leak)"
    echo "====================================================================================="
}

# ---------------------------
# Search files by regex patterns across the system (recursive, deduped)
# ---------------------------
search_special_files_by_regex() {
    print_heading "SEARCHING FILES BY REGEX (GLOBAL)"
    # Toggle crossing mount points (set to "true" to cross mounts)
    local CROSS_MOUNTS=false
    local patterns=(
        '.*(/|^)(id_rsa|id_dsa|id_ed25519)(\.backup|)?$'
        '.*\.(pem|key|p12|pfx)$'
        '.*(secret|credential|credentials|keyrings|passwd|password).*'
        '.*(\.env|\.env\.)$'
        '.*(config.*(secret|password)|.*secret.*config).*'
        '.*\.(sql|db|sqlite|dump)$'
        '.*(backup|bak|old|~|zip)$'
        '.*(aws|credentials|.aws/credentials)$'
        '.*(id_rsa\.pub|\.ssh/authorized_keys)$'
        '.*(.*token.*|.*jwt.*)'
    )

    get_color_for_pattern() {
      local pat="$1"
      case "$pat" in
        *id_rsa*|*pem*|*key*|*p12*|*pfx*|*credentials*|*aws*|*token*|*jwt*)
          printf "%s" "$RED_ON_YELLOW" ;;
        *password*|*passwd*|*secret*|*credential*)
          printf "%s" "$RED" ;;
        *\.env*|*\.sql*|*\.db*|*dump*)
          printf "%s" "$YELLOW" ;;
        *backup*|*bak*|*old*|*~)
          printf "%s" "$BLUE" ;;
        *)
          printf "%s" "$GREEN" ;;
      esac
    }

    local xdev_flag
    if $CROSS_MOUNTS; then xdev_flag=()
    else xdev_flag=(-xdev)
    fi
    declare -A result_map=()
    local pat d find_regex
    for pat in "${patterns[@]}"; do
        while IFS= read -r -d '' d; do
            result_map["$d"]="$pat"
        done < <(find / "${xdev_flag[@]}" -regextype posix-extended -type f -regex ".*${pat}" -printf '%p\0' 2>/dev/null)
    done
    if ((${#result_map[@]} == 0)); then
        printf "%b[!] No files matched the provided patterns.%b\n" "$GREEN" "$RESET"
        echo "====================================================================================="
        return
    fi
    printf "\n%b%s%b\n" "$RED" "Matched files (deduped):" "$RESET"
    local count=0
    for filepath in "${!result_map[@]}"; do
        ((count++))
        local matched_pattern="${result_map[$filepath]}"
        local color
        color=$(get_color_for_pattern "$matched_pattern")
        if stat_out=$(stat -c '%A %U:%G %s %y %n' -- "$filepath" 2>/dev/null); then
            printf "  %b%s%b\n" "$color" "$stat_out" "$RESET"
        else
            printf "  %b%s%b\n" "$color" "$filepath" "$RESET"
        fi
    done
    printf "\n%b[+] Total matched files:%b %d\n" "$YELLOW" "$RESET" "$count"
    echo "====================================================================================="
}

# ---------------------------
# Main execution
# ---------------------------
print_title_banner
print_basic_system_info
check_privileged_binaries
check_abnormal_permissions
search_special_files_by_regex
