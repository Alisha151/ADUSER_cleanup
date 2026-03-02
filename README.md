# Active Directory User Cleanup 🛠️

A PowerShell script to automatically manage inactive AD accounts:
- **Deactivate** accounts not used for 150+ days
- **Delete** accounts not used for 365+ days
- **Notify OU managers** via email (based on `ManagedBy` attribute)
- Log all actions to `ADCleanupLog.txt`

---

## 🚀 Usage
Run the script with AD privileges:
```powershell
.\CleanupADUsers.ps1
