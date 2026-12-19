# Terraform Installation and Setup Guide

This guide prepares your computer for the Terraform practical sessions. The main instructions are for **Windows 10/11**, using **Git Bash** as the terminal. Notes for Linux and macOS are included at the end.

## 1. Tools you need

| Tool | Purpose | Required? |
|---|---|---|
| Terraform CLI | Runs `terraform init`, `plan`, `apply` and other commands | Yes |
| Git for Windows / Git Bash | Provides a Bash-style terminal on Windows | Recommended for this course |
| VS Code or another editor | Creates and edits `.tf` files | Recommended |
| Cloud account | Needed only for practicals that create cloud resources | Only for cloud labs |

Terraform also works in PowerShell and Command Prompt. Git Bash is recommended here to match the command-line demonstrations.

## 2. Install Terraform on Windows

### Step 1 – Download Terraform

Open the official HashiCorp installation page:

https://developer.hashicorp.com/terraform/install

Select **Windows** and download the package that matches your computer. Most modern Windows computers use **AMD64 / x86_64 (64-bit)**. Do not select 386 (32-bit) unless your Windows installation is 32-bit.

The download is a ZIP file containing `terraform.exe`.

### Step 2 – Create an installation folder

1. Open File Explorer.
2. Open the `C:` drive.
3. Create a folder named `Terraform`.

The folder path should be:

```text
C:\Terraform
```

### Step 3 – Extract the Terraform executable

1. Open the downloaded ZIP file.
2. Extract `terraform.exe`.
3. Place it directly inside `C:\Terraform`.

Expected structure:

```text
C:\
└── Terraform\
    └── terraform.exe
```

Make sure the executable is not accidentally inside an extra nested folder.

### Step 4 – Add Terraform to the Windows PATH

PATH tells Windows where to find programs when you type their command names.

1. Press the Windows key and search for **Edit the system environment variables**.
2. Open it and select **Environment Variables**.
3. Under **User variables**, select `Path` and click **Edit**.
4. Click **New** and add:

```text
C:\Terraform
```

5. Click **OK** on all dialogs to save.

Add a new entry; do not delete or replace existing PATH entries.

### Step 5 – Verify Terraform

Close existing terminal windows and open a new PowerShell window.

Run:

```powershell
terraform version
```

You should see the installed Terraform CLI version.

To see where Windows finds Terraform:

```powershell
where.exe terraform
```

Expected path:

```text
C:\Terraform\terraform.exe
```

If Terraform is not recognized, confirm that `terraform.exe` is in `C:\Terraform`, that the folder (not the EXE file) is in PATH, and that you opened a new terminal after updating PATH.

## 3. Install Git Bash on Windows

Git Bash provides a Bash-style terminal and common shell commands such as `ls`, `pwd`, `mkdir` and `cd`.

### Step 1 – Download Git for Windows

Open:

https://git-scm.com/downloads/win

Download the installer for your Windows computer.

### Step 2 – Install Git

1. Run the downloaded installer.
2. Follow the setup wizard.
3. The default options are generally suitable for this course.
4. Complete the installation.

### Step 3 – Open Git Bash

1. Open the Windows Start menu.
2. Search for **Git Bash**.
3. Open it and run:

```bash
pwd
ls
mkdir terraform-practice
cd terraform-practice
git --version
terraform version
```

If Terraform works in PowerShell but not in Git Bash, close all Git Bash windows and open a new one. If it still fails, check the Windows PATH entry.

**Note:** Git Bash is a terminal. It does not install Terraform; Terraform and Git are separate tools.

## 4. Install a code editor (recommended)

You can write Terraform files in any text editor. VS Code is a convenient option.

Download:

https://code.visualstudio.com/

After installation:
1. Open VS Code.
2. Select **File → Open Folder**.
3. Create or open a folder for your Terraform practice.
4. Create files such as `main.tf` and `variables.tf`.

The HashiCorp Terraform extension for VS Code is optional. It provides syntax highlighting and editor assistance.

## 5. Verify the complete setup

Open a new Git Bash window and run:

```bash
terraform version
git --version
terraform -help
```

You should see the Terraform version, Git version and Terraform help information.

Terraform is now installed. You do not need to sign in to Azure or AWS just to check the Terraform version or write configuration files.

## 6. Create your first practice folder

In Git Bash:

```bash
mkdir terraform-learning
cd terraform-learning
```

Create a file named `main.tf` in this folder and add:

```hcl
terraform {
  required_version = ">= 1.5.0"
}
```

Run:

```bash
terraform init
```

Terraform initializes the working directory. This example does not connect to a cloud provider or create cloud resources.

## 7. Install Terraform on Ubuntu Linux

Use HashiCorp's current official instructions:

https://developer.hashicorp.com/terraform/install

Choose the Ubuntu instructions and follow the current repository and package installation steps on that page. This avoids relying on old repository keys or commands.

Verify:

```bash
terraform version
```

To install Git:

```bash
sudo apt update
sudo apt install git -y
git --version
```

## 8. Install Terraform on macOS

Open the official installation page:

https://developer.hashicorp.com/terraform/install

Choose the macOS instructions matching your Mac (Apple silicon or Intel), and follow the current steps.

Verify:

```bash
terraform version
git --version
```

## 9. Do I need an Azure or AWS account?

No. A cloud account is **not required to install Terraform**.

You need a cloud account and suitable permissions only when a practical creates or manages real cloud resources.

Examples:
- A Local provider practical can create local files without a cloud account.
- An AzureRM practical needs an Azure subscription and appropriate permissions.
- An AWS provider practical needs an AWS account and appropriate permissions.

Cloud resources can cost money. Review the Terraform plan and understand what will be created before running `terraform apply`.

## 10. Common problems

### `terraform` is not recognized / command not found

- Confirm `terraform.exe` exists in `C:\Terraform`.
- Confirm `C:\Terraform` is in the Windows Path environment variable.
- Close and reopen the terminal.
- Run `terraform version` again.

### Terraform works in PowerShell but not Git Bash

Close all Git Bash windows, open a new one, and run `terraform version`. Check that the Windows PATH contains `C:\Terraform`.

### Wrong download architecture

Most modern Windows computers use the 64-bit AMD64 / x86_64 package. Select the package matching your operating system.

### `terraform plan` says no configuration files are present

Terraform expects `.tf` configuration files in the current directory. Create a `.tf` file and run the command from that directory.

### Cloud authentication error

Terraform may be installed correctly. The practical may still need a cloud login, correct subscription/account selection, credentials or permissions.

## 11. Useful links

- Terraform installation: https://developer.hashicorp.com/terraform/install
- Terraform documentation: https://developer.hashicorp.com/terraform/docs
- Terraform Registry: https://registry.terraform.io/
- Git for Windows: https://git-scm.com/downloads/win
- Visual Studio Code: https://code.visualstudio.com/

## 12. Setup checklist

- [ ] Downloaded Terraform from the official HashiCorp website.
- [ ] Extracted `terraform.exe` into `C:\Terraform`.
- [ ] Added `C:\Terraform` to the Windows Path environment variable.
- [ ] Opened a new terminal.
- [ ] Confirmed `terraform version` works.
- [ ] Installed Git for Windows.
- [ ] Opened Git Bash and confirmed `git --version` works.
- [ ] Confirmed `terraform version` works in Git Bash.
- [ ] Installed a code editor (recommended).

## Final result

Your computer is ready for the Terraform lessons. Keep Terraform and Git Bash installed, and use a separate folder for each practical. You can now continue with Terraform configuration, providers, resources, variables, state and Azure deployments.
