# DevSnap for Windows

**DevSnap** (`devsnap.ps1`) is a portable, single-file PowerShell utility designed to snapshot and replicate a Windows development environment. 

Unlike traditional backup scripts that output separate configuration files, DevSnap is **self-contained**. When you take a snapshot, it gathers all your installed packages and extensions, serializes them, and safely embeds them *inside its own source code*. 

To replicate your setup, you simply copy `devsnap.ps1` to a new Windows PC and run it.

---

## Features

- **Winget Packages:** Captures and installs Windows applications via `winget`.
- **Chocolatey & Scoop:** Discovers and reinstalls developer tools and CLI utilities. (It will attempt to install these package managers on the target machine if they are missing).
- **VS Code Extensions:** Backs up and restores Visual Studio Code (and VS Code Insiders) extensions.
- **Unmanaged Registry Scan:** Flags applications installed outside of package managers (e.g., standard MSI/EXE installers) so you don't forget them.
- **Self-Embedding Data:** No need to juggle `.json` or `.txt` configuration files. The snapshot lives inside the `.ps1` script itself via Base64 serialization.

---

## Requirements

- **Windows 10 / Windows 11**
- **PowerShell 5.1** or higher.
- **Administrator Privileges:** Highly recommended, as many system-level packages (especially via Chocolatey and Winget) require elevation to install silently.
- Ensure PowerShell execution policies allow scripts to run:
  ```powershell
  Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
  ```

---

## Usage (Interactive Menu)

If you run the script without any parameters, it will launch an interactive, color-coded CLI menu:

```powershell
.\devsnap.ps1
```

The menu provides the following options:
1. **Backup Current PC:** Scans your current environment and writes the data into the script.
2. **Restore Target PC:** Reads the embedded data and installs everything on the current machine.
3. **Show Details of Saved Backup:** Prints a summary (and optionally, a detailed list) of everything currently saved inside the script.
4. **Clear Saved Backup Data:** Wipes the personal data from the script so it can be shared cleanly.
5. **Help & Usage Info:** Displays command-line argument help.
6. **Exit**

---

## Command-Line Arguments

You can bypass the menu for automation by using the following command-line flags:

### 1. Backup (`-Backup`)
Scans your system and saves the snapshot into the script.
```powershell
.\devsnap.ps1 -Backup
```

### 2. Restore (`-Restore`)
Installs the packages and extensions embedded in the script onto the current machine. 
```powershell
.\devsnap.ps1 -Restore
```
*Note: The restore process is idempotent. If a package is already installed, it will skip it.*

To skip all confirmation prompts during restoration (useful for completely unattended setups), add the `-Force` flag:
```powershell
.\devsnap.ps1 -Restore -Force
```

### 3. Show Data (`-Show`)
Displays what is currently embedded inside the script. It shows the original PC's name, OS, snapshot date, and gives you the option to print out the exhaustive list of applications and extensions.
```powershell
.\devsnap.ps1 -Show
```

### 4. Clear Data (`-Clear`)
Removes your personal embedded snapshot data, returning the script to a "clean" state. This is required if you want to push the script to GitHub or share it with others without leaking your personal application list.
```powershell
.\devsnap.ps1 -Clear
```

### 5. Help (`-Help`)
Prints standard usage instructions to the console.
```powershell
.\devsnap.ps1 -Help
```

---

## How it Works Under the Hood

1. **Serialization:** When `-Backup` runs, PowerShell creates a JSON object of your system state. This JSON is converted to a massive Base64 string to avoid syntax issues.
2. **Self-Modification:** The script reads its own file path from the disk, uses Regular Expressions to locate the `<DEVSNAP_DATA_START>` markers, injects the Base64 string, and overwrites itself.
3. **Restoration:** When you run `-Restore`, the script decodes the Base64 variable loaded into memory, parsing the original JSON and initiating Winget, Choco, Scoop, and Code CLI installation commands.
