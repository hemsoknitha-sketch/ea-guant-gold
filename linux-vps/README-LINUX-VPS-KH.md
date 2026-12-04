# MT5 EA v4 លើ Linux VPS ថ្មី (1GB RAM + Swap 3GB) — តែឯងឯករាជ

File ក្នុង folder នេះ (សរសេរថ្មីពីដំបូង មិនបាន copy ពី repo ណាទេ)៖
- `install-mt5-ea-linux-vps.sh` — ដំឡើង Wine + Xvfb + VNC + MT5 + service
- `optimize-vps-1gb.sh` — Swap 3GB + កែ memory (រត់មុនគេក៏បាន)
- `start-mt5-ea.sh` — launcher ដែល systemd ហៅ
- `mt5-ea.service` — auto-start MT5 ពេល VPS reboot
- `README-LINUX-VPS-KH.md` — ឯកសារនេះ

## ការពិតមុនគេ — 1GB RAM តឹងណាស់
MT5 ជាโปรแกรม Windows ដំណើរការលើ Linux តាម **Wine** (គ្មាន native Linux version ទេ)។
Wine + MT5 + Xvfb ប្រើ RAM ~500-800MB — លើ 1GB នៅសល់តិចណាស់ Swap 3GB ជួយកុំឲ្យ OOM kill តែ Swap យឺត (disk) ដូច្នេះ M1 EA អាច lag ពេលទីផ្សារញាប់។
**ច្បាប់លើ VPS នេះ៖** MT5 តែ 1 + Chart តែ 1 (XAUUSD M1) + គ្មាន Strategy Tester + គ្មាន browser ផ្សេង។
បើអាច upgrade ទៅ 2GB RAM ក្រោយកាន់តែប្រសើរ។ នេះមិនមែនជា Windows VPS ទេ — វាជា Linux + Wine។

## ជំហាន (Ubuntu 22.04/24.04)
### 1. Upload file ទៅ VPS
```bash
scp install-mt5-ea-linux-vps.sh optimize-vps-1gb.sh start-mt5-ea.sh mt5-ea.service user@VPS-IP:~/
scp Gold_M1_TrendRider_24x5_v4.ex5 Gold_M1_TrendRider_24x5_v4.mq5 user@VPS-IP:~/mt5-ea/
```
(បង្កើត folder `~/mt5-ea` មុនបើ scp បរាជ័យ៖ `ssh user@VPS-IP "mkdir -p ~/mt5-ea"`)

### 2. រត់ installer (លើ VPS, ជា root/sudo)
```bash
sudo bash ~/optimize-vps-1gb.sh
sudo bash ~/install-mt5-ea-linux-vps.sh
```
Script នឹង៖ បង្កើត Swap 3GB, ដំឡើង Wine/Xvfb/VNC/Openbox, download MT5 installer ពី MetaQuotes, បើក VNC port 5900។

### 3. First-time GUI តាម VNC (ធ្វើម្តងគត់)
- VNC client (RealVNC / TightVNC / Remmina) → `VPS-IP:5900` + VNC password ដែលអ្នកដាក់ពេល install។
- ក្នុង VNC terminal៖
```bash
export WINEPREFIX=~/.wine-mt5 WINEARCH=win64 DISPLAY=:99
wine ~/mt5-setup/mt5setup.exe
```
- បើក MT5 → File → Login to Trade Account → **Login 52135153, Server GTCGlobalSA-Server 2** → វាយ password ខ្លួនឯង (កុំផ្ញើ password មកខ្ញុំ) → tick Save password។
- MT5 បើក chart XAUUSD M1 មួយគត់។ Tools → Options → Charts → Max bars 5000, ដក News ចេញ។

### 4. ដាក់ EA
```bash
sudo bash ~/install-mt5-ea-linux-vps.sh --copy-ea
```
- ក្នុង MT5 (VNC)៖ Navigator → Expert Advisors → Refresh → អូស `Gold_M1_TrendRider_24x5_v4` លើ chart XAUUSD M1 → tick **Allow Algo Trading** → Inputs៖ **InpMaxDailyLossUSD = 3, InpMaxOpenPositions = 1** (សម្រាប់ $34.11) → OK → Save Template។
- ពិនិត្យ dashboard EA បង្ហាញ Algo ENABLED ហើយ Open 0/10។

### 5. Auto-start (headless)
```bash
sudo systemctl enable --now mt5-ea.service
sudo systemctl status mt5-ea.service
free -h
```
- ចាប់ពីពេលនេះ MT5 ដំណើរការដោយគ្មាន VNC (Xvfb virtual display) ហើយ reboot វិញក៏បើកខ្លួនឯង។
- បើ service restart MT5 វិញ ការ login ដែល save ទុកនឹងប្រើឡើងវិញ។

### 6. មើលពី iPhone
- App MT5 → Login 52135153 មើល trade/បិទ position ដោយដៃ។
- VNC app (bVNC / RealVNC) → `VPS-IP:5900` គ្រប់គ្រងពេញលេញ (បើក port 5900 តែតាម SSH tunnel បើអាច)។

## ពិនិត្យសុខភាព
```bash
free -h                 # RAM + Swap — បើ Swap ប្រើ >1GB ជាប់គ្នា = តឹងពេក
sudo systemctl status mt5-ea.service
ps aux | grep -i terminal64   # MT5 កំពុងរត់ទេ
tail -20 /var/log/xvfb.log
```
- **កុំបិទ VPS / កុំ stop service ពេលមាន open position** — EA គ្រប់គ្រង SL/Trail មិនបានទេបើ MT5 មិនរត់។
- **កុំដំណើរការ EA ដូចគ្នា 2 កន្លែង** (PC + VPS លើ account ដូចគ្នា = double trade, Magic ដូចគ្នា 20260101)។ ជ្រើស 1 ប៉ុណ្ណោះ៖ PC ឬ VPS នេះ។

## អ្វីដែលមិនទាន់បានផ្ទៀងផ្ទាត់
- Script ទាំងនេះខ្ញុំបានត្រួតតែ `bash -n` (syntax) + ASCII ប៉ុណ្ណោះ — **មិនទាន់បានរត់លើ VPS Linux ពិតទេ**។ បើ install បរាជ័យនៅជំហានណា ផ្ញើ error message មកខ្ញុំ។
- កុំដាក់ password / login ក្នុង file ឬ chat — វាយក្នុង MT5 login dialog តែប៉ុណ្ណោះ។
