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
	local title_text="$1"
	local tagline="$2"
	local title
	local max_width
	local tagline_len
	local content_width
	local inner_width
	local outer_width

	# Try to use figlet if available, else fallback to plain text
	if command -v figlet >/dev/null 2>&1; then
	  title="$(figlet "$title_text")"
	else
	  title="$title_text"
	fi

	max_width=$(echo "$title" | awk '{ sub(/[ \t]+$/, ""); print length }' | sort -nr | head -n1)
	tagline_len=${#tagline}
	if (( tagline_len > max_width )); then
	content_width=$tagline_len
	else content_width=$max_width
	fi
	inner_width=$(( content_width + 4 ))
	outer_width=$(( inner_width + 2 ))

	echo -n '+'; printf '=%.0s' $(seq 1 "$outer_width"); echo '+'
	{
	printf "|+"; printf -- '-%.0s' $(seq 1 "$inner_width"); echo "+|"
	while IFS= read -r line; do
	  line_trimmed=$(echo -n "$line" | sed 's/[[:space:]]*$//')
	  printf "|| %-*s ||\n" $((content_width + 2)) "$line_trimmed"
	done <<< "$title"
	printf "|+"; printf -- '-%.0s' $(seq 1 "$inner_width"); echo "+|"
	}
	{
	printf "|+"; printf -- '-%.0s' $(seq 1 "$inner_width"); echo "+|"
	local pad_left pad_right centered_tagline
	pad_left=$(( (content_width - tagline_len) / 2 ))
	pad_right=$(( content_width - tagline_len - pad_left ))
	centered_tagline="$(printf '%*s%s%*s' "$pad_left" '' "$tagline" "$pad_right" '')"
	printf "|| %-*s ||\n" $((content_width + 2)) "$centered_tagline"
	printf "|+"; printf -- '-%.0s' $(seq 1 "$inner_width"); echo "+|"
	}
	echo -n '+'; printf '=%.0s' $(seq 1 "$outer_width"); echo '+'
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
    print_heading "CHECKING SUID, SGID, AND FILE CAPABILITIES (REGEX-DRIVEN)"
    local regex_patterns=(
        '^/bin(/.*)?$'
        '^/sbin(/.*)?$'
        '^/usr(/.*)?$'
        '^/usr/local(/.*)?$'
        '^/opt(/.*)?$'
        '^/home/[^/]+(/.*)?$'
        '^/var(/.*)?$'
        '^/root(/.*)?$'
        '^/etc(/.*)?$'
    )
    echo "[+] Discovering directories that match regex patterns for binary search..."
    declare -A dir_map=()
    local pat d
    for pat in "${regex_patterns[@]}"; do
        while IFS= read -r -d '' d; do
            dir_map["$d"]=1
        done < <(find / -xdev -regextype posix-extended -regex "$pat" -type d -print0 2>/dev/null)
    done
    if ((${#dir_map[@]} == 0)); then
        dir_map["/bin"]=1
        dir_map["/sbin"]=1
        dir_map["/usr"]=1
        dir_map["/usr/local"]=1
        dir_map["/opt"]=1
        dir_map["/home"]=1
    fi
    local matched_dirs=()
    for d in "${!dir_map[@]}"; do
        matched_dirs+=("$d")
    done

    # ---- SUID Search ----
    printf "\n%b%s%b\n" "$RED" "[+] Searching recursively for SUID binaries..." "$RESET"
    declare -A suid_map=()
    for d in "${matched_dirs[@]}"; do
        [[ -z "$d" ]] && continue
        while IFS= read -r -d '' f; do
            suid_map["$f"]=1
        done < <(find "$d" -xdev -type f -perm -4000 -printf '%p\0' 2>/dev/null)
    done
    if ((${#suid_map[@]})); then
        for f in "${!suid_map[@]}"; do
            printf "  %b%s%b\n" "$YELLOW" "$f" "$RESET"
        done
    else
        printf "%b[!] No SUID binaries found%b\n" "$GREEN" "$RESET"
    fi

    # ---- SGID Search ----
    printf "\n%b%s%b\n" "$RED" "[+] Searching recursively for SGID binaries..." "$RESET"
    declare -A sgid_map=()
    for d in "${matched_dirs[@]}"; do
        [[ -z "$d" ]] && continue
        while IFS= read -r -d '' f; do
            sgid_map["$f"]=1
        done < <(find "$d" -xdev -type f -perm -2000 -printf '%p\0' 2>/dev/null)
    done
    if ((${#sgid_map[@]})); then
        for f in "${!sgid_map[@]}"; do
            printf "  %b%s%b\n" "$BLUE" "$f" "$RESET"
        done
    else
        printf "%b[!] No SGID binaries found%b\n" "$GREEN" "$RESET"
    fi

    # ---- Capabilities Search ----
    if command -v getcap >/dev/null 2>&1; then
        printf "\n%b%s%b\n" "$RED" "[+] Searching recursively for binaries with capabilities..." "$RESET"
        local caps_found=false
        for d in "${matched_dirs[@]}"; do
            [[ -z "$d" ]] && continue
            local caps
            caps=$(getcap -r "$d" 2>/dev/null)
            if [[ -n "$caps" ]]; then
                caps_found=true
                echo "$caps" | while IFS= read -r line; do
                    printf "  %b%s%b\n" "$PURPLE" "$line" "$RESET"
                done
            fi
        done
        if ! $caps_found; then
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
    print_heading "CHECKING FOR ABNORMAL FILE OWNERSHIP AND PERMISSIONS (REGEX-DRIVEN)"
    local current_user
    current_user=$(whoami)
    local regex_patterns=(
        '^/etc(/.*)?$'
        '^/usr(/.*)?$'
        '^/bin(/.*)?$'
        '^/sbin(/.*)?$'
        '^/usr/local(/.*)?$'
        '^/opt(/.*)?$'
        '^/home/[^/]+(/.*)?$'
        '^/var(/.*)?$'
        '^/root(/.*)?$'
    )
    echo "[+] Discovering directories that match regex patterns..."
    declare -A dir_map=()
    local pat d
    for pat in "${regex_patterns[@]}"; do
        while IFS= read -r -d '' d; do
            dir_map["$d"]=1
        done < <(find / -xdev -regextype posix-extended -regex "$pat" -type d -printf '%p\0' 2>/dev/null)
    done
    if ((${#dir_map[@]} == 0)); then
        dir_map["/etc"]=1
        dir_map["/usr"]=1
        dir_map["/bin"]=1
        dir_map["/sbin"]=1
        dir_map["/usr/local"]=1
        dir_map["/home"]=1
    fi
    local matched_dirs=()
    for d in "${!dir_map[@]}"; do
        matched_dirs+=("$d")
    done
    echo "[+] Searching recursively for items owned by '${current_user}' in matched directories..."
    declare -A owned_map=()
    local f
    for d in "${matched_dirs[@]}"; do
        [[ -z "$d" ]] && continue
        while IFS= read -r -d '' f; do
            owned_map["$f"]=1
        done < <(find "$d" -xdev -user "$current_user" -printf '%p\0' 2>/dev/null)
    done
    if ((${#owned_map[@]})); then
        printf "\n%b%s%b\n" "$RED" "Files/Dirs owned by ${current_user} in inspected paths:" "$RESET"
        for f in "${!owned_map[@]}"; do
            if stat_out=$(stat -c '%A %U:%G %s %y %n' -- "$f" 2>/dev/null); then
                printf "  %b%s%b\n" "$YELLOW" "$stat_out" "$RESET"
            else
                printf "  %b%s%b\n" "$YELLOW" "$f" "$RESET"
            fi
        done
    else
        printf "%b[!] No files/dirs owned by %s found in inspected paths.%b\n" "$GREEN" "$current_user" "$RESET"
    fi
    echo "[+] Searching recursively for writable files/directories in inspected paths..."
    declare -A writable_map=()
    for d in "${matched_dirs[@]}"; do
        [[ -z "$d" ]] && continue
        if [[ -w "$d" ]]; then
            writable_map["$d"]=1
        fi
        while IFS= read -r -d '' f; do
            writable_map["$f"]=1
        done < <(find "$d" -xdev \( -type f -o -type d \) -writable -printf '%p\0' 2>/dev/null)
    done
    if ((${#writable_map[@]})); then
        printf "\n%b%s%b\n" "$RED" "Writable sensitive items found (recursive):" "$RESET"
        for f in "${!writable_map[@]}"; do
            if stat_out=$(stat -c '%A %U:%G %s %y %n' -- "$f" 2>/dev/null); then
                printf "  %b%s%b\n" "$PURPLE" "$stat_out" "$RESET"
            else
                printf "  %b%s%b\n" "$PURPLE" "$f" "$RESET"
            fi
        done
    else
        printf "%b[!] No writable items detected in inspected paths.%b\n" "$GREEN" "$RESET"
    fi
    echo "[+] Searching recursively for readable files/directories in inspected paths..."
    declare -A readable_map=()
    for d in "${matched_dirs[@]}"; do
        [[ -z "$d" ]] && continue
        if [[ -r "$d" ]]; then
            readable_map["$d"]=1
        fi
        while IFS= read -r -d '' f; do
            readable_map["$f"]=1
        done < <(find "$d" -xdev \( -type f -o -type d \) -readable -printf '%p\0' 2>/dev/null)
    done
    if ((${#readable_map[@]})); then
        printf "\n%b%s%b\n" "$YELLOW" "Readable sensitive items found (recursive):" "$RESET"
        for f in "${!readable_map[@]}"; do
            if stat_out=$(stat -c '%A %U:%G %s %y %n' -- "$f" 2>/dev/null); then
                printf "  %b%s%b\n" "$BLUE" "$stat_out" "$RESET"
            else
                printf "  %b%s%b\n" "$BLUE" "$f" "$RESET"
            fi
        done
    else
        printf "%b[!] No readable items detected in inspected paths.%b\n" "$GREEN" "$RESET"
    fi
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
print_title_banner " KERNEL ASCENT " "Kernel Ascent - Ascend to Root, descend to Boot."
print_basic_system_info
check_privileged_binaries
check_abnormal_permissions
search_special_files_by_regex
