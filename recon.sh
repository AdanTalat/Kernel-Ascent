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
# Declaring some Very Important Variables
# ---------------------------
declare -a SUDO_VERSIONS_CVE=("CVE-2025-32463:1.9.14" "CVE-2025-32463:1.9.14p1" "CVE-2025-32463:1.9.14p2" "CVE-2025-32463:1.9.15" "CVE-2025-32463:1.9.15p1" "CVE-2025-32463:1.9.15p2" "CVE-2025-32463:1.9.15p3" "CVE-2025-32463:1.9.15p4" "CVE-2025-32463:1.9.15p5" "CVE-2025-32463:1.9.15p5p1" "CVE-2025-32463:1.9.16" "CVE-2025-32463:1.9.16p1" "CVE-2025-32463:1.9.16p2" "CVE-2025-32463:1.9.16p3" "CVE-2025-32463:1.9.17" "CVE-2025-32463:1.9.17p1" "CVE-2025-32462:1.8.8" "CVE-2025-32462:1.8.9" "CVE-2025-32462:1.8.9p1" "CVE-2025-32462:1.8.9p2" "CVE-2025-32462:1.8.9p3" "CVE-2025-32462:1.8.9p4" "CVE-2025-32462:1.8.9p5" "CVE-2025-32462:1.8.10" "CVE-2025-32462:1.8.10p1" "CVE-2025-32462:1.8.10p2" "CVE-2025-32462:1.8.10p3" "CVE-2025-32462:1.8.11" "CVE-2025-32462:1.8.11p1" "CVE-2025-32462:1.8.11p2" "CVE-2025-32462:1.8.12" "CVE-2025-32462:1.8.13" "CVE-2025-32462:1.8.14" "CVE-2025-32462:1.8.14p1" "CVE-2025-32462:1.8.14p2" "CVE-2025-32462:1.8.14p3" "CVE-2025-32462:1.8.15" "CVE-2025-32462:1.8.16" "CVE-2025-32462:1.8.17" "CVE-2025-32462:1.8.17p1" "CVE-2025-32462:1.8.18" "CVE-2025-32462:1.8.18p1" "CVE-2025-32462:1.8.19" "CVE-2025-32462:1.8.19p1" "CVE-2025-32462:1.8.19p2" "CVE-2025-32462:1.8.20" "CVE-2025-32462:1.8.20p1" "CVE-2025-32462:1.8.20p2" "CVE-2025-32462:1.8.21" "CVE-2025-32462:1.8.21p1" "CVE-2025-32462:1.8.21p2" "CVE-2025-32462:1.8.22" "CVE-2025-32462:1.8.23" "CVE-2025-32462:1.8.24" "CVE-2025-32462:1.8.25" "CVE-2025-32462:1.8.25p1" "CVE-2025-32462:1.8.26" "CVE-2025-32462:1.8.27" "CVE-2025-32462:1.8.28" "CVE-2025-32462:1.8.28p1")
declare -a KERNEL_VERSIONS_CVE=("CVE-2024-26686:3.2" "CVE-2022-3649:3.2" "CVE-2024-26687:3.2" "CVE-2022-3646:3.2" "CVE-2022-0001:3.2" "CVE-2022-0002:3.2" "CVE-2023-52615:3.2" "CVE-2023-52614:3.2" "CVE-2023-52617:3.2" "CVE-2023-52619:3.2" "CVE-2023-52618:3.2" "CVE-2023-3159:3.2" "CVE-2022-0480:3.2" "CVE-2023-52429:3.2" "CVE-2022-23825:3.2" "CVE-2023-52629:3.2" "CVE-2022-1679:3.2" "CVE-2022-21123:3.2" "CVE-2023-6535:3.2" "CVE-2023-0459:3.2" "CVE-2023-0458:3.2" "CVE-2023-0597:3.2" "CVE-2024-26594:3.2" "CVE-2023-4623:3.2" "CVE-2022-3636:3.2" "CVE-2022-3635:3.2" "CVE-2023-5178:3.2" "CVE-2022-3202:3.2" "CVE-2024-24861:3.2" "CVE-2023-39189:3.2" "CVE-2023-1077:3.2" "CVE-2023-51780:3.2" "CVE-2024-26745:3.2" "CVE-2023-51781:3.2" "CVE-2024-26743:3.2" "CVE-2023-3108:3.2" "CVE-2024-26748:3.2" "CVE-2023-28772:3.2" )
declare -a CAPABILITIES=("aria2c" "arp" "as" "base64" "bash" "busybox" "capsh" "chmod" "chown" "cp" "curl" "dash" "date" "dd" "dmsetup" "docker" "env" "file" "find" "flock" "ftp" "gdb" "gimp" "git" "grep" "gzip" "head" "hexdump" "hping3" "id" "ionice" "ip" "jjs" "jq" "zsh" "jrunscript" "ksh" "less" "ln" "lua" "make" "man" "mawk" "more" "mount" "mv" "nano" "nasm" "nc" "nice" "nl" "nmap" "node" "od" "openssl" "passwd" "perl" "php" "pic" "ping" "pip" "python" "readelf" "restic" "rev" "rpm" "rpmquery" "rsync" "ruby" "xz" "run-parts" "scp" "sed" "setarch" "sh" "shuf" "smbclient" "socat" "sort" "ssh" "start-stop-daemon" "stdbuf" "strace" "strings" "sysctl" "systemctl" "tac" "tail" "tar" "taskset" "tclsh" "tcpdump" "tee" "telnet" "tftp" "time" "timeout" "tmux" "top" "touch" "tr" "tshark" "ul" "umount" "unexpand" "uniq" "unshare" "unzip" "update-alternatives" "uudecode" "uuencode" "vi" "view" "vim" "vimdiff" "w3m" "wall" "watch" "wc" "wget" "whiptail" "whois" "wish" "xargs" "xxd" "yash" "zathura" "zip")
declare -a SGID_BINARY=("aria2c" "arp" "as" "base64" "bash" "busybox" "capsh" "chmod" "chown" "cp" "curl" "dash" "date" "dd" "dmsetup" "docker" "env" "file" "find" "flock" "ftp" "gdb" "gimp" "git" "grep" "gzip" "head" "hexdump" "hping3" "id" "ionice" "ip" "jjs" "jq" "node" "jrunscript" "ksh" "less" "ln" "lua" "make" "man" "mawk" "more" "mount" "mv" "nano" "nasm" "nc" "nice" "nl" "nmap" "od" "php" "openssl" "passwd" "perl" "pic" "ping" "pip" "python" "readelf" "restic" "rev" "rpm" "rpmquery" "rsync" "ruby" "run-parts" "scp" "sed" "setarch" "sh" "shuf" "smbclient" "socat" "sort" "ssh" "start-stop-daemon" "stdbuf" "strace" "strings" "sysctl" "systemctl" "tac" "tail" "tar" "taskset" "tclsh" "tcpdump" "tee" "telnet" "tftp" "time" "timeout" "tmux" "top" "touch" "tr" "tshark" "ul" "umount" "unexpand" "uniq" "unshare" "unzip" "update-alternatives" "uudecode" "uuencode" "vi" "view" "vim" "vimdiff" "w3m" "wall" "watch" "wc" "wget" "whiptail" "whois" "wish" "xargs" "xxd" "xz" "yash" "zathura" "zip" "zsh")
declare -a SUDO_BINARIES=("apt" "apt-get" "aria2c" "arp" "as" "ash" "at" "awk" "base64" "bash" "bc" "bpftrace" "bridge" "busybox" "bzip2" "capsh" "cat" "chmod" "chown" "chroot" "cmp" "column" "comm" "cp" "cpio" "crontab" "csh" "curl" "cut" "dash" "date" "dd" "dialog" "diff" "dmesg" "dmsetup" "docker" "dosbox" "ed" "efibootmgr" "emacs" "env" "eqn" "expand" "expect" "file" "find" "fish" "flock" "fmt" "fold" "ftp" "gawk" "gcc" "gdb" "gimp" "git" "grep" "gtester" "gzip" "hd" "head" "hexdump" "highlight" "hping3" "iconv" "id" "iftop" "ionice" "ip" "iptables" "jjs" "jq" "jrunscript" "ksh" "ksshell" "kubectl" "less" "lftp" "ln" "loginctl" "logsave" "look" "ltrace" "lua" "lualatex" "make" "man" "mawk" "minicom" "more" "mount" "mtr" "mv" "mysql" "nano" "nasm" "nawk" "nc" "neovim" "nice" "nl" "nm" "nmap" "node" "nohup" "nroff" "nsenter" "od" "openssl" "openvpn" "pandoc" "passwd" "paste" "pdb" "perl" "pg" "php" "pic" "pico" "ping" "pip" "pkexec" "pkg" "posix" "pr" "printf" "ps" "ptx" "python" "rake" "readelf" "restic" "rev" "rlwrap" "rpm" "rpmquery" "rsh" "rsync" "ruby" "run-parts" "rview" "sam" "scp" "screen" "script" "sed" "setarch" "sftp" "sh" "shuf" "slsh" "smbclient" "socat" "soelim" "sort" "split" "sqlite3" "ssh" "start-stop-daemon" "stdbuf" "strace" "strings" "su" "sudo" "sysctl" "systemctl" "tac" "tail" "tar" "taskset" "tclsh" "tcpdump" "tee" "telnet" "terraform" "tftp" "tic" "time" "vi" "timeout" "tmux" "top" "touch" "tput" "tr" "troff" "tshark" "ul" "umount" "unexpand" "uniq" "unshare" "unzip" "wc" "wget" "xz" "update-alternatives" "uudecode" "uuencode" "vagrant" "view" "vim" "vimdiff" "vipw" "w3m" "wall" "watch" "whiptail" "whois" "wish" "xargs" "xxd" "yash" "zathura" "zip" "zsh" "zsoelim")
declare -a SUID_BINARIES=("ab" "agetty" "apt" "apt-get" "ar" "aria2c" "arp" "as" "ash" "at" "awk" "base64" "bash" "bc" "bpftrace" "bridge" "busybox" "bzip2" "capsh" "cat" "chmod" "chown" "chroot" "cmp" "column" "comm" "cp" "cpio" "crontab" "csh" "curl" "cut" "dash" "date" "dd" "dialog" "diff" "dmesg" "dmsetup" "docker" "dosbox" "ed" "efibootmgr" "emacs" "env" "eqn" "expand" "expect" "file" "find" "fish" "flock" "fmt" "fold" "ftp" "gawk" "gcc" "gdb" "gimp" "git" "grep" "gtester" "gzip" "hd" "head" "hexdump" "highlight" "hping3" "iconv" "id" "iftop" "ionice" "ip" "iptables" "jjs" "jq" "jrunscript" "ksh" "ksshell" "kubectl" "less" "lftp" "ln" "loginctl" "logsave" "look" "ltrace" "lua" "lualatex" "make" "man" "mawk" "minicom" "more" "mount" "mtr" "mv" "mysql" "nano" "nasm" "nawk" "nc" "neovim" "nice" "nl" "nm" "nmap" "node" "nohup" "nroff" "nsenter" "od" "openssl" "openvpn" "pandoc" "passwd" "paste" "pdb" "perl" "pg" "php" "pic" "pico" "ping" "pip" "pkexec" "pkg" "posix" "pr" "printf" "ps" "ptx" "python" "rake" "readelf" "restic" "rev" "rlwrap" "rpm" "rpmquery" "rsh" "rsync" "ruby" "run-parts" "rview" "sam" "scp" "screen" "script" "sed" "setarch" "sftp" "sh" "shuf" "slsh" "smbclient" "socat" "soelim" "sort" "split" "sqlite3" "ssh" "start-stop-daemon" "stdbuf" "strace" "strings" "su" "sudo" "sysctl" "systemctl" "tac" "tail" "tar" "taskset" "tclsh" "tcpdump" "tee" "telnet" "terraform" "tftp" "tic" "time" "timeout" "tmux" "top" "touch" "tput" "tr" "troff" "tshark" "ul" "umount" "unexpand" "uniq" "unshare" "unzip" "update-alternatives" "uudecode" "uuencode" "vagrant" "vi" "view" "vim" "vimdiff" "vipw" "w3m" "wall" "watch" "wc" "xz" "wget" "whiptail" "whois" "wish" "xargs" "xxd" "yash" "zathura" "zip" "zsh" "zsoelim")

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
# A Function to print some basic System information
# ---------------------------
print_basic_system_info() {
	print_heading "GET BASIC INFORMATION"

	# User id, current user, and Hostname
	colored_kv "User ID (id):" "$(id)"
	colored_kv "Current User (whoami):" "$(whoami)"
	colored_kv "Hostname:" "$(hostname)"
	colored_kv "Fully Qualified Hostname:" "$(hostname -f 2>/dev/null || echo "N/A")"
	colored_kv "Domain Name:" "$(dnsdomainname 2>/dev/null || echo "N/A")"

	# IP addresses (print each on its own colored line)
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
	local kernel_v
	kernel_v="$(uname -r)"
	colored_kv "Kernel Version:" "$kernel_v"
	colored_kv "Architecture:" "$(uname -m)"

	# Check for matching Kernel CVEs (exact match only)
	local matching_kernel_cves=""
	for cve_entry in "${KERNEL_VERSIONS_CVE[@]}"; do
		IFS=':' read -r cve_id ver <<< "$cve_entry"
		if [[ "$kernel_v" == "$ver" ]]; then
			matching_kernel_cves+="$cve_id "
		fi
	done
	if [[ -n "$matching_kernel_cves" ]]; then
		colored_kv "Matching Kernel CVEs:" "${matching_kernel_cves% }"
	else
		colored_kv "Matching Kernel CVEs:" "--- None found ---"
	fi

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
	  sudo_v="$(sudo --version 2>/dev/null | head -n1 | awk '{print $3}' || echo "sudo present")"
	else
	  sudo_v="Not installed"
	fi
	colored_kv "Sudo Version:" "$sudo_v"

	# Check for matching Sudo CVEs (exact match only)
	local matching_sudo_cves=""
	if [[ "$sudo_v" != "Not installed" && "$sudo_v" != "sudo present" ]]; then
		for cve_entry in "${SUDO_VERSIONS_CVE[@]}"; do
			IFS=':' read -r cve_id ver <<< "$cve_entry"
			if [[ "$sudo_v" == "$ver" ]]; then
				matching_sudo_cves+="$cve_id "
			fi
		done
	fi
	if [[ -n "$matching_sudo_cves" ]]; then
		colored_kv "Matching Sudo CVEs:" "${matching_sudo_cves% }"
	else
		colored_kv "Matching Sudo CVEs:" "--- None found ---"
	fi

	colored_kv "Bash Version:" "$BASH_VERSION"
	colored_kv "Shell:" "$SHELL"
	colored_kv "Terminal:" "$TERM"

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
	colored_kv "Uptime:" "$(uptime -p)"
	colored_kv "Last Boot:" "$(who -b | awk '{print $3, $4}')"
	colored_kv "Current Date:" "$(date)"
	echo "+-----------------------------------------------------------------------------------+"
	colored_kv "Memory Info (in MB):" ""
	free -m | awk 'NR==1{printf "  %s\n",$0} NR==2{printf "  %s\n",$0}'
	echo "+-----------------------------------------------------------------------------------+"
	colored_kv "Disk Usage (/):" ""
	df -h / | awk 'NR==1{printf "  %s\n",$0} NR==2{printf "  %s\n",$0}'
	echo "+-----------------------------------------------------------------------------------+"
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
    print_heading "CHECKING SUID, SGID, SUDO, AND FILE CAPABILITIES"
    printf "%b[+] Searching for SUID binaries in the system%b\n" "$RED" "$RESET"
    local suid_bins
    suid_bins=$(find / -xdev -perm -u=s -type f -ls 2>/dev/null)
    if [[ -n "$suid_bins" ]]; then
        printf "  %bAll SUID binaries found:%b\n" "$YELLOW" "$RESET"
        echo "$suid_bins" | while IFS= read -r line; do
            printf "    %b%s%b\n" "$YELLOW" "$line" "$RESET"
        done
    else
        printf "%b[!] No SUID binaries found%b\n" "$GREEN" "$RESET"
    fi

    printf "\n%b[+] SUID binaries that match predefined list%b\n" "$RED" "$RESET"
    local matched_suid=""
    local count_suid=0
    echo "$suid_bins" | while IFS= read -r line; do
        local bin_path
        bin_path=$(echo "$line" | awk '{print $11}')
        local bname
        bname=$(basename "$bin_path")
        if [[ " ${SUID_BINARIES[@]} " =~ " $bname " ]]; then
            matched_suid+="$line\n"
            ((count_suid++))
        fi
    done
    if [[ -n "$matched_suid" ]]; then
        printf "  %bMatched SUID binaries (%d found):%b\n" "$YELLOW" "$count_suid" "$RESET"
        printf "%b%s%b" "$YELLOW" "$matched_suid" "$RESET"
    else
        printf "%b[!] No matching SUID binaries found%b\n" "$GREEN" "$RESET"
    fi

    printf "\n%b[+] Searching for SGID binaries in the system%b\n" "$RED" "$RESET"
    local sgid_bins
    sgid_bins=$(find / -xdev -perm -g=s -type f -ls 2>/dev/null)
    if [[ -n "$sgid_bins" ]]; then
        printf "  %bAll SGID binaries found:%b\n" "$BLUE" "$RESET"
        echo "$sgid_bins" | while IFS= read -r line; do
            printf "    %b%s%b\n" "$BLUE" "$line" "$RESET"
        done
    else
        printf "%b[!] No SGID binaries found%b\n" "$GREEN" "$RESET"
    fi

    printf "\n%b[+] SGID binaries that match predefined list%b\n" "$RED" "$RESET"
    local matched_sgid=""
    local count_sgid=0
    echo "$sgid_bins" | while IFS= read -r line; do
        local bin_path
        bin_path=$(echo "$line" | awk '{print $11}')
        local bname
        bname=$(basename "$bin_path")
        if [[ " ${SGID_BINARY[@]} " =~ " $bname " ]]; then
            matched_sgid+="$line\n"
            ((count_sgid++))
        fi
    done
    if [[ -n "$matched_sgid" ]]; then
        printf "  %bMatched SGID binaries (%d found):%b\n" "$BLUE" "$count_sgid" "$RESET"
        printf "%b%s%b" "$BLUE" "$matched_sgid" "$RESET"
    else
        printf "%b[!] No matching SGID binaries found%b\n" "$GREEN" "$RESET"
    fi

    printf "\n%b[+] Searching for binaries with capabilities in the system%b\n" "$RED" "$RESET"
    if command -v getcap >/dev/null 2>&1; then
        local caps
        caps=$(getcap -r / 2>/dev/null)
        if [[ -n "$caps" ]]; then
            printf "  %bAll binaries with capabilities found:%b\n" "$PURPLE" "$RESET"
            echo "$caps" | while IFS= read -r line; do
                printf "    %b%s%b\n" "$PURPLE" "$line" "$RESET"
            done
        else
            printf "%b[!] No binaries with capabilities found%b\n" "$GREEN" "$RESET"
        fi
    else
        printf "%b[!] getcap command not found%b\n" "$YELLOW" "$RESET"
    fi

    printf "\n%b[+] Binaries with capabilities that match predefined list%b\n" "$RED" "$RESET"
    if command -v getcap >/dev/null 2>&1; then
        local matched_caps=""
        local count_caps=0
        echo "$caps" | while IFS= read -r line; do
            local bin
            bin=$(echo "$line" | awk '{print $1}')
            local bname
            bname=$(basename "$bin")
            if [[ " ${CAPABILITIES[@]} " =~ " $bname " ]]; then
                matched_caps+="$line\n"
                ((count_caps++))
            fi
        done
        if [[ -n "$matched_caps" ]]; then
            printf "  %bMatched binaries with capabilities (%d found):%b\n" "$PURPLE" "$count_caps" "$RESET"
            printf "%b%s%b" "$PURPLE" "$matched_caps" "$RESET"
        else
            printf "%b[!] No matching binaries with capabilities found%b\n" "$GREEN" "$RESET"
        fi
    else
        printf "%b[!] getcap command not found%b\n" "$YELLOW" "$RESET"
    fi

    printf "\n%b[+] Searching for SUDO binaries in the system that match predefined list%b\n" "$RED" "$RESET"
    local matched_sudo=""
    local count_sudo=0
    for bin in "${SUDO_BINARIES[@]}"; do
        if command -v "$bin" >/dev/null 2>&1; then
            local path
            path=$(which "$bin")
            local ls_output
            ls_output=$(ls -ld "$path" 2>/dev/null)
            if [[ -n "$ls_output" ]]; then
                matched_sudo+="$ls_output\n"
                ((count_sudo++))
            fi
        fi
    done
    if [[ -n "$matched_sudo" ]]; then
        printf "  %bMatched SUDO binaries (%d found):%b\n" "$RED" "$count_sudo" "$RESET"
        printf "%b%s%b" "$RED" "$matched_sudo" "$RESET"
    else
        printf "%b[!] No matching SUDO binaries found%b\n" "$GREEN" "$RESET"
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
# print_basic_system_info
check_privileged_binaries
# check_abnormal_permissions
# search_special_files_by_regex
