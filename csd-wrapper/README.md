# Cisco Anyconnect CSD wrapper for OpenConnect

# Setting wrapper
```bash
mkdir -p ~/.cisco
cp -L wrapper.sh ~/.cisco/wrapper.sh
```

# Use wrapper
```bash
openconnect your.vpn.com --user="yourName" --passwd-on-stdin --csd-wrapper="$HOME/.cisco/wrapper.sh"
```

# Source and license
`wrapper.sh` is a modified copy of [trojans/csd-wrapper.sh](https://gitlab.com/openconnect/openconnect/-/blob/v8.20/trojans/csd-wrapper.sh) from OpenConnect v8.20; the header of the file lists its authors and changes.
It is licensed under the GNU LGPL, version 2.1 only, see [LICENSE](LICENSE).
