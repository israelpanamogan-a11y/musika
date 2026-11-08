"""
Musika Startup - MVP (Gigs + Recruitment)
Stack: Python (Flask) + HTML + CSS + PostgreSQL
Run: python app.py  ->  http://127.0.0.1:5000
DB config: .env -> DATABASE_URL (default: postgresql://postgres:postgres@localhost:5432/musika)
"""
import os
from datetime import datetime
from functools import wraps
from flask import Flask, render_template, request, redirect, url_for, session, flash, g
from werkzeug.security import generate_password_hash, check_password_hash
import psycopg2
import psycopg2.extras
import psycopg2.errors

try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

app = Flask(__name__)
app.secret_key = os.getenv("SECRET_KEY", "musika-mvp-secret-change-me")
DATABASE_URL = os.getenv("DATABASE_URL", "postgresql://postgres:postgres@localhost:5432/musika")


# ---------- DB helpers ----------
def get_db():
    if "db" not in g:
        g.db = psycopg2.connect(DATABASE_URL, cursor_factory=psycopg2.extras.RealDictCursor)
        g.db.autocommit = False
    return g.db

@app.teardown_appcontext
def close_db(exc=None):
    db = g.pop("db", None)
    if db is not None:
        db.close()

def q_fetchall(sql, params=()):
    db = get_db()
    cur = db.cursor()
    cur.execute(sql, params)
    return cur.fetchall()

def q_fetchone(sql, params=()):
    db = get_db()
    cur = db.cursor()
    cur.execute(sql, params)
    return cur.fetchone()

def q_execute(sql, params=(), returning=False):
    db = get_db()
    cur = db.cursor()
    cur.execute(sql, params)
    row = cur.fetchone() if returning else None
    db.commit()
    return row

def init_db():
    db = get_db()
    cur = db.cursor()
    cur.execute("""
    CREATE TABLE IF NOT EXISTS users (
        id SERIAL PRIMARY KEY,
        role TEXT NOT NULL DEFAULT 'musician',
        name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        location TEXT DEFAULT '',
        created_at TEXT NOT NULL
    );
    CREATE TABLE IF NOT EXISTS musician_profiles (
        user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        genre TEXT DEFAULT '',
        bio TEXT DEFAULT '',
        rate_min INTEGER DEFAULT 0,
        available TEXT DEFAULT 'yes',
        demo_link TEXT DEFAULT ''
    );
    CREATE TABLE IF NOT EXISTS gigs (
        id SERIAL PRIMARY KEY,
        client_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        genre_needed TEXT DEFAULT '',
        location TEXT DEFAULT '',
        date TEXT DEFAULT '',
        budget INTEGER DEFAULT 0,
        description TEXT DEFAULT '',
        status TEXT DEFAULT 'open',
        created_at TEXT NOT NULL
    );
    CREATE TABLE IF NOT EXISTS applications (
        id SERIAL PRIMARY KEY,
        gig_id INTEGER NOT NULL REFERENCES gigs(id) ON DELETE CASCADE,
        musician_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        message TEXT DEFAULT '',
        demo_link TEXT DEFAULT '',
        status TEXT DEFAULT 'pending',
        created_at TEXT NOT NULL,
        UNIQUE(gig_id, musician_id)
    );
    CREATE TABLE IF NOT EXISTS invites (
        id SERIAL PRIMARY KEY,
        recruiter_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        musician_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        message TEXT DEFAULT '',
        status TEXT DEFAULT 'sent',
        created_at TEXT NOT NULL
    );
    CREATE TABLE IF NOT EXISTS reviews (
        id SERIAL PRIMARY KEY,
        to_user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        from_user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        gig_id INTEGER DEFAULT NULL,
        rating INTEGER NOT NULL,
        comment TEXT DEFAULT '',
        created_at TEXT NOT NULL
    );
    """)
    db.commit()

def current_user():
    if "user_id" not in session:
        return None
    return q_fetchone("SELECT * FROM users WHERE id = %s", (session["user_id"],))

def login_required(f):
    @wraps(f)
    def decorated(*args, **kwargs):
        if current_user() is None:
            flash("Please log in first.", "error")
            return redirect(url_for("login"))
        return f(*args, **kwargs)
    return decorated

@app.context_processor
def inject_user():
    return {"me": current_user()}

def now_str():
    return datetime.now().strftime("%Y-%m-%d %H:%M")


# ---------- Routes ----------
@app.route("/")
def index():
    gigs = q_fetchall(
        "SELECT gigs.*, users.name AS client_name FROM gigs "
        "JOIN users ON users.id = gigs.client_id "
        "WHERE  gigs.status='open' ORDER BY gigs.id DESC LIMIT 6"
    )
    musicians = q_fetchall(
        "SELECT users.*, musician_profiles.genre, musician_profiles.rate_min, musician_profiles.available "
        "FROM users LEFT JOIN musician_profiles ON musician_profiles.user_id = users.id "
        "WHERE users.role='musician' ORDER BY users.id DESC LIMIT 6"
    )
    total_gigs = q_fetchone("SELECT COUNT(*) AS c FROM gigs WHERE status='open'")["c"]
    total_mus = q_fetchone("SELECT COUNT(*) AS c FROM users WHERE role='musician'")["c"]
    return render_template("index.html", gigs=gigs, musicians=musicians,
                           total_gigs=total_gigs, total_mus=total_mus)


@app.route("/signup", methods=["GET", "POST"])
def signup():
    if request.method == "POST":
        name = request.form.get("name", "").strip()
        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")
        role = request.form.get("role", "musician")
        location = request.form.get("location", "").strip()
        if role not in ("musician", "client", "recruiter"):
            role = "musician"
        if not name or not email or not password:
            flash("Name, email and password are required.", "error")
            return redirect(url_for("signup"))
        try:
            row = q_execute(
                "INSERT INTO users (role, name, email, password_hash, location, created_at) "
                "VALUES (%s,%s,%s,%s,%s,%s) RETURNING id",
                (role, name, email, generate_password_hash(password), location, now_str()),
                returning=True)
            user_id = row["id"]
            if role == "musician":
                q_execute("INSERT INTO musician_profiles (user_id) VALUES (%s)", (user_id,))
            session["user_id"] = user_id
            flash(f"Welcome to Musika, {name}!", "success")
            return redirect(url_for("dashboard") if role != "musician" else url_for("profile"))
        except psycopg2.errors.UniqueViolation:
            get_db().rollback()
            flash("Email already registered. Try logging in.", "error")
            return redirect(url_for("signup"))
        except psycopg2.IntegrityError:
            get_db().rollback()
            flash("Email already registered. Try logging in.", "error")
            return redirect(url_for("signup"))
    return render_template("signup.html")


@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        email = request.form.get("email", "").strip().lower()
        password = request.form.get("password", "")
        user = q_fetchone("SELECT * FROM users WHERE email = %s", (email,))
        if user and check_password_hash(user["password_hash"], password):
            session["user_id"] = user["id"]
            flash(f"Welcome back, {user['name']}!", "success")
            return redirect(url_for("dashboard"))
        flash("Invalid email or password.", "error")
        return redirect(url_for("login"))
    return render_template("login.html")


@app.route("/logout")
def logout():
    session.clear()
    return redirect(url_for("index"))


# ----- GIGS -----
@app.route("/gigs")
def gigs():
    q = request.args.get("q", "").strip()
    location = request.args.get("location", "").strip()
    genre = request.args.get("genre", "").strip()
    sql = ("SELECT gigs.*, users.name AS client_name FROM gigs "
           "JOIN users ON users.id = gigs.client_id WHERE gigs.status='open'")
    params = []
    if q:
        sql += " AND (gigs.title ILIKE %s OR gigs.description ILIKE %s)"
        params += [f"%{q}%", f"%{q}%"]
    if location:
        sql += " AND gigs.location ILIKE %s"
        params.append(f"%{location}%")
    if genre:
        sql += " AND gigs.genre_needed ILIKE %s"
        params.append(f"%{genre}%")
    sql += " ORDER BY gigs.id DESC"
    rows = q_fetchall(sql, tuple(params))
    return render_template("gigs.html", gigs=rows, q=q, location=location, genre=genre)


@app.route("/gigs/<int:gig_id>", methods=["GET", "POST"])
def gig_detail(gig_id):
    gig = q_fetchone(
        "SELECT gigs.*, users.name AS client_name FROM gigs "
        "JOIN users ON users.id = gigs.client_id WHERE gigs.id = %s", (gig_id,))
    if not gig:
        flash("Gig not found.", "error")
        return redirect(url_for("gigs"))
    me = current_user()
    already_applied = False
    if me and me["role"] == "musician":
        r = q_fetchone("SELECT id FROM applications WHERE gig_id=%s AND musician_id=%s",
                       (gig_id, me["id"]))
        already_applied = r is not None
    if request.method == "POST":
        if not me:
            return redirect(url_for("login"))
        if me["role"] != "musician":
            flash("Only musicians can apply to gigs.", "error")
            return redirect(url_for("gig_detail", gig_id=gig_id))
        try:
            q_execute(
                "INSERT INTO applications (gig_id, musician_id, message, demo_link, status, created_at) "
                "VALUES (%s,%s,%s,%s,%s,%s)",
                (gig_id, me["id"], request.form.get("message", ""),
                 request.form.get("demo_link", ""), "pending", now_str()))
            flash("Application sent!", "success")
        except psycopg2.IntegrityError:
            get_db().rollback()
            flash("You already applied to this gig.", "error")
        return redirect(url_for("gig_detail", gig_id=gig_id))
    apps = []
    if me and me["id"] == gig["client_id"]:
        apps = q_fetchall(
            "SELECT applications.*, users.name AS musician_name FROM applications "
            "JOIN users ON users.id = applications.musician_id "
            "WHERE gig_id=%s ORDER BY applications.id DESC", (gig_id,))
    return render_template("gig_detail.html", gig=gig, already_applied=already_applied, apps=apps)


@app.route("/post-gig", methods=["GET", "POST"])
@login_required
def post_gig():
    me = current_user()
    if me["role"] not in ("client", "recruiter"):
        flash("Only clients/recruiters can post gigs. Make a client account to hire.", "error")
        return redirect(url_for("gigs"))
    if request.method == "POST":
        q_execute(
            "INSERT INTO gigs (client_id, title, genre_needed, location, date, budget, description, status, created_at) "
            "VALUES (%s,%s,%s,%s,%s,%s,%s,'open',%s)",
            (me["id"], request.form.get("title", "").strip(),
             request.form.get("genre_needed", "").strip(), request.form.get("location", "").strip(),
             request.form.get("date", "").strip(), int(request.form.get("budget") or 0),
             request.form.get("description", "").strip(), now_str()))
        flash("Gig posted!", "success")
        return redirect(url_for("dashboard"))
    return render_template("post_gig.html")


@app.route("/dashboard")
@login_required
def dashboard():
    me = current_user()
    if me["role"] == "musician":
        apps = q_fetchall(
            "SELECT applications.*, gigs.title AS gig_title, gigs.status AS gig_status "
            "FROM applications JOIN gigs ON gigs.id = applications.gig_id "
            "WHERE applications.musician_id=%s ORDER BY applications.id DESC", (me["id"],))
        invites = q_fetchall(
            "SELECT invites.*, users.name AS recruiter_name FROM invites "
            "JOIN users ON users.id = invites.recruiter_id "
            "WHERE invites.musician_id=%s ORDER BY invites.id DESC", (me["id"],))
        return render_template("dashboard.html", apps=apps, invites=invites)
    else:
        my_gigs = q_fetchall("SELECT * FROM gigs WHERE client_id=%s ORDER BY id DESC", (me["id"],))
        incoming = q_fetchall(
            "SELECT applications.*, users.name AS musician_name, gigs.title AS gig_title "
            "FROM applications JOIN users ON users.id = applications.musician_id "
            "JOIN gigs ON gigs.id = applications.gig_id "
            "WHERE gigs.client_id=%s ORDER BY applications.id DESC", (me["id"],))
        sent = q_fetchall(
            "SELECT invites.*, users.name AS musician_name FROM invites "
            "JOIN users ON users.id = invites.musician_id "
            "WHERE invites.recruiter_id=%s ORDER BY invites.id DESC", (me["id"],))
        return render_template("dashboard.html", my_gigs=my_gigs, incoming=incoming, sent=sent)


@app.route("/applications/<int:app_id>/<action>")
@login_required
def app_action(app_id, action):
    me = current_user()
    app_row = q_fetchone(
        "SELECT applications.*, gigs.client_id FROM applications "
        "JOIN gigs ON gigs.id = applications.gig_id WHERE applications.id=%s", (app_id,))
    if not app_row or app_row["client_id"] != me["id"]:
        flash("Not allowed.", "error")
        return redirect(url_for("dashboard"))
    if action in ("accepted", "rejected"):
        q_execute("UPDATE applications SET status=%s WHERE id=%s", (action, app_id))
        if action == "accepted":
            q_execute("UPDATE gigs SET status='booked' WHERE id=%s", (app_row["gig_id"],))
        flash(f"Application {action}.", "success")
    return redirect(url_for("dashboard"))


# ----- RECRUITMENT -----
@app.route("/musicians")
def musicians():
    q = request.args.get("q", "").strip()
    genre = request.args.get("genre", "").strip()
    location = request.args.get("location", "").strip()
    sql = ("SELECT users.*, musician_profiles.genre, musician_profiles.bio, "
           "musician_profiles.rate_min, musician_profiles.available, musician_profiles.demo_link "
           "FROM users LEFT JOIN musician_profiles ON musician_profiles.user_id = users.id "
           "WHERE users.role='musician'")
    params = []
    if q:
        sql += " AND (users.name ILIKE %s OR musician_profiles.bio ILIKE %s)"
        params += [f"%{q}%", f"%{q}%"]
    if genre:
        sql += " AND musician_profiles.genre ILIKE %s"
        params.append(f"%{genre}%")
    if location:
        sql += " AND users.location ILIKE %s"
        params.append(f"%{location}%")
    sql += " ORDER BY users.id DESC"
    rows = q_fetchall(sql, tuple(params))
    return render_template("musicians.html", musicians=rows, q=q, genre=genre, location=location)


@app.route("/musicians/<int:user_id>", methods=["GET", "POST"])
def musician_detail(user_id):
    mus = q_fetchone(
        "SELECT users.*, musician_profiles.genre, musician_profiles.bio, "
        "musician_profiles.rate_min, musician_profiles.available, musician_profiles.demo_link "
        "FROM users LEFT JOIN musician_profiles ON musician_profiles.user_id = users.id "
        "WHERE users.id=%s AND users.role='musician'", (user_id,))
    if not mus:
        flash("Musician not found.", "error")
        return redirect(url_for("musicians"))
    me = current_user()
    if request.method == "POST":
        if not me:
            return redirect(url_for("login"))
        kind = request.form.get("kind", "invite")
        if kind == "invite":
            if me["role"] not in ("client", "recruiter"):
                flash("Only clients/recruiters can send invites.", "error")
                return redirect(url_for("musician_detail", user_id=user_id))
            q_execute(
                "INSERT INTO invites (recruiter_id, musician_id, message, status, created_at) VALUES (%s,%s,%s,%s,%s)",
                (me["id"], user_id, request.form.get("message", ""), "sent", now_str()))
            flash("Recruitment invite sent!", "success")
        elif kind == "review":
            rating = int(request.form.get("rating") or 5)
            q_execute(
                "INSERT INTO reviews (to_user_id, from_user_id, rating, comment, created_at) VALUES (%s,%s,%s,%s,%s)",
                (user_id, me["id"], max(1, min(5, rating)), request.form.get("comment", ""), now_str()))
            flash("Review posted!", "success")
        return redirect(url_for("musician_detail", user_id=user_id))
    reviews = q_fetchall(
        "SELECT reviews.*, users.name AS from_name FROM reviews "
        "JOIN users ON users.id = reviews.from_user_id "
        "WHERE to_user_id=%s ORDER BY id DESC", (user_id,))
    return render_template("musician_detail.html", m=mus, reviews=reviews)


# ----- OWN PROFILE -----
@app.route("/profile", methods=["GET", "POST"])
@login_required
def profile():
    me = current_user()
    prof = None
    if me["role"] == "musician":
        prof = q_fetchone("SELECT * FROM musician_profiles WHERE user_id=%s", (me["id"],))
    if request.method == "POST":
        name = request.form.get("name", me["name"]).strip()
        location = request.form.get("location", me["location"]).strip()
        q_execute("UPDATE users SET name=%s, location=%s WHERE id=%s", (name, location, me["id"]))
        if me["role"] == "musician":
            q_execute(
                "UPDATE musician_profiles SET genre=%s, bio=%s, rate_min=%s, available=%s, demo_link=%s WHERE user_id=%s",
                (request.form.get("genre", ""), request.form.get("bio", ""),
                 int(request.form.get("rate_min") or 0), request.form.get("available", "yes"),
                 request.form.get("demo_link", ""), me["id"]))
        flash("Profile saved!", "success")
        return redirect(url_for("profile"))
    return render_template("profile.html", prof=prof)


@app.route("/seed-demo")
def seed_demo():
    """One-click demo data for class presentation."""
    if q_fetchone("SELECT COUNT(*) AS c FROM users")["c"] > 0:
        return redirect(url_for("index"))
    demo_users = [
        ("musician", "Luna Acoustic", "luna@musika.ph", "Manila", "Acoustic / Pop"),
        ("musician", "DJ Kiko Beats", "kiko@musika.ph", "Cebu", "EDM / Hip-hop"),
        ("client", "Sunset Bar", "sunset@bar.ph", "Makati", ""),
        ("recruiter", "Star Label PH", "star@label.ph", "Quezon City", ""),
    ]
    ids = {}
    for role, name, email, loc, genre in demo_users:
        row = q_execute(
            "INSERT INTO users (role,name,email,password_hash,location,created_at) VALUES (%s,%s,%s,%s,%s,%s) RETURNING id",
            (role, name, email, generate_password_hash("password123"), loc, now_str()), returning=True)
        uid = row["id"]
        ids[email] = uid
        if role == "musician":
            q_execute(
                "INSERT INTO musician_profiles (user_id, genre, bio, rate_min, available, demo_link) VALUES (%s,%s,%s,%s,%s,%s)",
                (uid, genre, f"Hi! I am {name}, available for gigs and sessions.", 3000, "yes", "https://youtube.com"))
    q_execute(
        "INSERT INTO gigs (client_id,title,genre_needed,location,date,budget,description,status,created_at) VALUES (%s,%s,%s,%s,%s,%s,%s,'open',%s)",
        (ids["sunset@bar.ph"], "Friday Night Acoustic Set", "Acoustic", "Makati", "2026-10-24", 5000, "2-hour set, own guitar. PA provided.", now_str()))
    q_execute(
        "INSERT INTO gigs (client_id,title,genre_needed,location,date,budget,description,status,created_at) VALUES (%s,%s,%s,%s,%s,%s,%s,'open',%s)",
        (ids["star@label.ph"], "Session Vocalist for Recording", "Pop", "Quezon City", "2026-10-30", 8000, "Looking for female vocalist for single demo.", now_str()))
    flash("Demo data loaded: login luna@musika.ph / password123", "success")
    return redirect(url_for("index"))


@app.route("/db-health")
def db_health():
    try:
        r = q_fetchone("SELECT version() AS v")
        return {"ok": True, "db": "postgres", "version": r["v"][:80]}
    except Exception as e:
        return {"ok": False, "error": str(e)}, 500


if __name__ == "__main__":
    with app.app_context():
        init_db()
    # host="0.0.0.0" makes the app reachable from your phone / emulator on the same network
    app.run(debug=True, host="0.0.0.0", port=5000)
