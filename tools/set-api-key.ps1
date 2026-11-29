<#
Stores the Open Cloud API key as this GitHub repo's ROBLOX_API_KEY secret.
The key is read from hidden input and handed to `gh secret set` through a
temporary file, so it never shows on screen, in the terminal history, or on a
command line.

Run it yourself in a terminal at the repo root (not through Claude):
    powershell -ExecutionPolicy Bypass -File tools/set-api-key.ps1
#>
$ErrorActionPreference = "Stop"

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
	throw "The GitHub CLI (gh) isn't on PATH. Install it, then open a new terminal."
}
# gh reads the repo from git, so it fails without git on PATH.
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
	throw "git isn't on PATH. Add Git for Windows' cmd folder (usually C:\Program Files\Git\cmd) to PATH, then open a new terminal."
}
gh auth status *> $null
if ($LASTEXITCODE -ne 0) {
	throw "Sign in to GitHub first with: gh auth login"
}

$secure = Read-Host -AsSecureString "Paste the Open Cloud API key (it stays hidden), then press Enter"
$key = [System.Net.NetworkCredential]::new("", $secure).Password.Trim()
if ($key.Length -eq 0) {
	throw "No key was entered, so nothing was stored."
}
if ($key -match "\s") {
	throw "The key contains spaces or line breaks. Copy it again from the Creator Dashboard."
}
# In this hidden prompt, Ctrl+V can type an invisible control character
# instead of pasting, which CI later rejects. A key is printable ASCII only.
if ($key -match "[^\x21-\x7E]") {
	throw "That isn't a key: it has invisible characters in it, so the paste most likely didn't go through. Run this again and paste with a right-click instead of Ctrl+V."
}
Write-Host "Read a key of $($key.Length) characters. Roblox API keys are a few hundred characters long."

# Piping a string to a program in Windows PowerShell adds a line break, which
# gh would store as part of the secret. A file written without one avoids that.
$keyFile = New-TemporaryFile
try {
	[System.IO.File]::WriteAllText($keyFile.FullName, $key)
	$gh = Start-Process gh -ArgumentList "secret", "set", "ROBLOX_API_KEY" `
		-RedirectStandardInput $keyFile.FullName -NoNewWindow -Wait -PassThru
	if ($gh.ExitCode -ne 0) {
		throw "gh secret set failed, so the key wasn't stored."
	}
} finally {
	Remove-Item $keyFile.FullName -Force
}
Write-Host "Stored ROBLOX_API_KEY. GitHub only ever shows its name from now on."
