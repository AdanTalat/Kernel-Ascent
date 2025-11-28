# Kernel Ascent

**Ascend to Root, Descend to Boot** - A comprehensive system reconnaissance and vulnerability intelligence framework for security auditing and privilege escalation analysis.

## Overview

Kernel Ascent is a hybrid security assessment toolkit that combines local system enumeration with vulnerability intelligence aggregation. It provides security professionals with comprehensive insights into system hardening gaps, privilege escalation vectors, and vulnerability exposure.

## Core Components

### System Reconnaissance (`recon.sh`)
A 1,000+ line bash script performing comprehensive system auditing:

- **Host Profiling**:
  - Kernel version, distribution, sudo version, system architecture
- **Privilege Assessment**: 
  - SUID/SGID binary detection with exploit mapping
  - File capability analysis
  - Sudo permissions auditing
- **File System Analysis**:
  - Abnormal ownership and permissions
  - World-writable files and directories  
  - Sensitive file discovery via regex patterns
- **Risk-Based Color Coding**:
  - Critical vectors (kernel, sudo, UID 0)
  - Exploitable binaries and sensitive data
  - Suspicious configurations and user information

**Usage**:
```bash
./recon.sh                          # Standard Audit Run
./recon.sh --report /tmp/report.pdf # Generate PDF Report
./recon.sh --report                 # Auto-named Report
```

### Vulnerability Intelligence (`generate.py`)
Python-based vulnerability data aggregation from multiple sources:

- **Debian Security Tracker**: Linux, sudo, bash, openssl, glibc packages
- **CIRCL CVE Search**: Kernel and sudo CPE matching
- **OSV.dev API**: Debian and PyPI ecosystem vulnerabilities

**Usage**:
```bash
python3 generate.py --output vulndb.csv
```

## Repository Structure

```
Kernel-Ascent/
├── recon.sh                 # Main reconnaissance script
├── generate.py              # Vulnerability data aggregator
├── database/                # CVE databases and exploit mappings
│   ├── Kernel-CVEs-List.json
│   ├── Sudo-CVE-ID-List.json
│   ├── Exploits-DB-SSSC.json
│   └── Permissions-List.json
├── scripts/                 # Database generation utilities
│   ├── exploits-BAC.sh      # Bash array creator for exploits
│   ├── kernel-BAC.sh        # Kernel CVE array generator
│   ├── perms-BAC.sh         # Permission list converter
│   ├── sudo    # GTFOBins exploit fetcher
├── src/                     # Vulnerability fetchers
│   ├── fetch_debian.py
│   ├── fetch_circl.py
│   └── fetch_osv.py
├── demo-docker/             # Vulnerable test environment
│   ├── Dockerfile
│   ├── run-docker.sh
│   └── helping-cmds.txt
└── requirements.txt         # Python dependencies
```

## Key Features

### Advanced Reporting
- **Multi-format Output**: PDF reports with compressed text fallback
- **Professional Structure**: Executive summaries, critical findings, remediation guides
- **Auto-detection**: Uses available system tools (enscript, groff, a2ps + ps2pdf)

### Intelligent Detection
- **Exploit Mapping**: Associates binaries with known privilege escalation techniques
- **CVE Correlation**: Matches system versions with known vulnerabilities
- **Context-Aware Analysis**: Risk-prioritized findings with actionable remediation

### Comprehensive Coverage
- 1,000+ SUID/SGID binaries tracked
- 5,000+ kernel CVE mappings
- Real-time vulnerability intelligence aggregation
- Cross-platform compatibility (Linux, Alpine, Debian, Ubuntu)

## Installation & Requirements

**System Requirements**: Python ≥ 3.8, Bash ≥ 5.0

```bash
# Install Python dependencies
pip install -r requirements.txt

# Ensure script executability
chmod +x recon.sh
```

## Demo Environment

Test the toolkit in a controlled vulnerable environment:

```bash
cd demo-docker
./run-docker.sh
```

The demo container includes:
- Intentionally misconfigured permissions
- Multiple user accounts with varying sudo privileges
- Simulated sensitive files and credentials
- Vulnerable sudo version (1.9.10) for testing

## Typical workflow

1. **System Assessment**
   ```bash
   ./recon.sh --report system_audit.pdf
   ```

2. **Vulnerability Intelligence Gathering**
   ```bash
   python3 generate.py -o vulnerability_db.csv
   ```
4. Review `reports/result.json` or run `jq` to inspect matches and follow `ref` links for details.

---

3. **Correlation & Analysis**
   - Cross-reference recon.sh findings with vulnerability database
   - Identify exploitable configurations matching system versions
   - Generate targeted remediation strategies

## Database Management

The project includes utilities for maintaining and converting security databases:

```bash
# Update exploit mappings from GTFOBins
python3 scripts/fetch-exploits.py

# Convert JSON databases to bash arrays
./scripts/exploits-BAC.sh database/Exploits-DB-SSSC.json database/exploits.sh

# Generate filtered kernel CVE lists
./scripts/kernel-BAC.sh KERNEL_VERSIONS_CVE database/Kernel-CVEs-List.json
```

## Integration Capabilities

- **Automated Pipelines**: Integrate recon.sh into CI/CD security checks
- **Custom Mappings**: Extend database files for organization-specific software
- **Reporting Integration**: Combine with existing vulnerability management systems
- **Offline Operation**: Local database support for air-gapped environments

## Security Considerations

Kernel Ascent is designed for:
- Authorized security auditing and penetration testing
- System hardening and compliance validation
- Security research and education

**Warning**: Unauthorized use on systems without explicit permission may violate applicable laws and regulations.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## License

- Yasir Mehmood (@Theleopard65)
- Adan Talat (@AdanTalat)
- Ayesha (@BlackAye-sha)
---

*Kernel Ascent - Comprehensive system security assessment through intelligent reconnaissance and vulnerability correlation.*
