# Combined Week 18 Final Examination Walkthrough & Natural Teleprompter Script

**Repositories Covered:**
- **INFOMAN1 (`week18/`):** `https://github.com/geoxify/infoman1/tree/main/week18`
- **WEBDEV2 (`finals`):** `https://github.com/geoxify/webdev2/tree/finals`
- **Target Duration:** ~11–13 minutes (natural pace, clear screen zoom, zero rushed jumps)
- **YouTube Visibility:** **Unlisted** (test playback in an Incognito/signed-out window before submitting)

> Mirror of [`webdev2/docs/week18/walkthrough_script.md`](https://github.com/geoxify/webdev2/blob/finals/docs/week18/walkthrough_script.md) — see the full Chapters 1–7 cues and narration there; quick pre-recording setup commands are provided below.

---

## Pre-Recording Setup (Do This BEFORE Hitting Record)

1. **Terminal 1 (Running App):**
   ```powershell
   Get-Content webdev2\.env.local | ForEach-Object { if ($_ -match '^([^=]+)=(.*)$') { Set-Item "Env:$($matches[1])" $matches[2] } }
   $env:SEED_DEMO_USERS = "false"
   java -jar webdev2\target\webdev2-0.0.1-SNAPSHOT.jar --spring.profiles.active=release
   ```
2. **Terminal 2 (Demo PowerShell Window — preload variables off-screen and `cls`):**
   ```powershell
   $envMap = @{}
   Get-Content webdev2\.env.local | ForEach-Object { if ($_ -match '^([^=]+)=(.*)$') { $envMap[$matches[1]] = $matches[2] } }
   $appPass = $envMap['DB_PASSWORD']
   $repPass = $envMap['REPORT_DB_PASSWORD']
   $mgrPass = $envMap['DEMO_MANAGER_PASSWORD']
   $rdrPass = $envMap['DEMO_READER_PASSWORD']
   $ownPass = $envMap['DEMO_OWNER_PASSWORD']
   cls
   ```
3. **Browser Window:** `http://localhost:8080/` (signed out, 110% zoom).
4. **VS Code Tabs Ready:** `schema.sql`, `views.sql`, `transactions_and_savepoint.sql`, `config.js`, `app.js`, `PetController.java`, `PetService.java`, `AppointmentService.java`, `SecurityConfig.java`, `maven_verify_output.txt`, `restore_verification.txt`.
