# 📱 Running Musika on Your Phone (Same Wi-Fi, No Android Studio)

Run the Musika Flask app on your PC, then open it from your phone's browser.
Both devices just need to be on the **same Wi-Fi network**.

---

## Prerequisites

- ✅ Python installed on the PC (with `psycopg2`, `flask`, `python-dotenv` — see `requirements.txt`)
- ✅ PostgreSQL running locally, database `musika` created (see main `README.md`)
- ✅ PC and phone connected to the **same Wi-Fi**

> ⚠️ Campus/dorm/office Wi-Fi sometimes blocks device-to-device connections.
> A phone's mobile data/hotspot or a home router usually works. If the page won't load, try your own hotspot (connect the PC to it too).

---

## Step 1 — Allow port 5000 through Windows Firewall (one-time)

1. Press the **Windows key** → type `firewall` → open **"Windows Defender Firewall with Advanced Security"**
2. Left panel: click **Inbound Rules**
3. In the rule list, **right-click → New Rule…**
4. **Rule Type:** `Port` → Next
5. **Protocol and Ports:** protocol **TCP**, **Specific local ports:** `5000` → Next
6. **Action:** **Allow the connection** → Next
7. **Profile:** check ☑ Domain ☑ Private ☑ Public (Public matters if your Wi-Fi is marked "Public") → Next
8. **Name:** `Musika Flask 5000` → Finish

<details>
<summary>Alternative: one-line terminal method</summary>

Open Command Prompt **as administrator** and run:

```
netsh advfirewall firewall add rule name="Musika Flask 5000" dir=in action=allow protocol=TCP localport=5000
```

</details>

---

## Step 2 — Start the app on the PC

Open a terminal in the project folder:

```bash
python app.py
```

You should see:

```
Running on http://0.0.0.0:5000
```

(`0.0.0.0` means the server accepts connections from other devices — this is already configured in `app.py`.)

**Keep this terminal open while demoing.**

---

## Step 3 — Find your PC's IP address

In a **new** terminal:

```bash
ipconfig
```

Under your Wi-Fi adapter, find **IPv4 Address**, e.g.:

```
IPv4 Address. . . . . . . . . . . : 192.168.1.15
```

📝 Note this down — this is the address your phone will open.

---

## Step 4 — Open Musika on the phone

1. Connect the phone to the **same Wi-Fi** as the PC
2. Open **Chrome** (or any browser) on the phone
3. Go to (use YOUR IPv4 from Step 3):

```
http://192.168.1.15:5000
```

4. If the database is empty, load demo data once by visiting:

```
http://192.168.1.15:5000/seed-demo
```

**Demo logins** (password: `password123`):
| Role | Email |
|------|-------|
| Musician | luna@musika.ph |
| Musician | kiko@musika.ph |
| Client (venue) | sunset@bar.ph |
| Recruiter (label) | star@label.ph |

---

## Troubleshooting

| Problem | Fix |
|---------|-----|
| Page doesn't load / "taking too long" | Firewall rule missing (redo Step 1) or IP changed (redo Step 3) |
| `localhost:5000` works on PC, phone can't connect | It's firewall or "AP isolation" on the router — try your phone's hotspot: connect the PC to the phone's hotspot, then use the PC's new IP |
| Page loads but DB errors | PostgreSQL isn't running — start the Postgres service on the PC |
| `Address already in use` when starting | Another `python app.py` is still open — close the old terminal |
| Phone can't reach PC on campus Wi-Fi | Many campus routers block devices talking to each other. Use your own phone hotspot or a personal router instead |
| IP changed since last time | Public Wi-Fi reassigns IPs — re-run `ipconfig` and use the new IPv4 |

---

## Quick recap (TL;DR)

```
1. python app.py                 (on PC, leave running)
2. ipconfig                      (on PC → note IPv4, e.g. 192.168.1.15)
3. http://192.168.1.15:5000      (on phone, same Wi-Fi)
4. .../seed-demo                 (first time only, to load demo data)
```
