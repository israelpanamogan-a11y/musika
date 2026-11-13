"""Demo seed: python -m app.seed [--force]

Creates realistic Philippine demo data: 8 musicians, 2 clients, 2 recruiters,
6 gigs, applications, invites and reviews. All passwords: password123
"""
import argparse
import asyncio
from datetime import date, timedelta
from decimal import Decimal

from sqlalchemy import delete, func, select

from app.core.security import hash_password
from app.db.session import SessionMaker
from app.models import Application, Gig, Invite, MusicianProfile, Review, User

TODAY = date.today()

MUSICIANS: list[tuple[str, str, str, list[str], int, bool, str]] = [
    ("Luna Acoustic", "luna@musika.ph", "Manila", ["Acoustic", "Pop"], 3000, True,
     "Acoustic covers and original OPM pop. Cafes, weddings and events."),
    ("DJ Kiko Beats", "kiko@musika.ph", "Cebu", ["EDM", "Hip-hop"], 4500, True,
     "Club DJ and promoter. Open format: hip-hop, house, mashups."),
    ("Marco Mendoza", "marco@musika.ph", "Quezon City", ["Guitar", "Acoustic"], 2800, False,
     "Session guitarist - classical and fingerstyle. Studio and live."),
    ("Aria Santos", "aria@musika.ph", "Cebu", ["Vocalist", "Pop", "R&B"], 5000, True,
     "Powerhouse session vocalist. Recording, jingles and live bands."),
    ("The Manila Strings", "manilastrings@musika.ph", "Manila", ["Band", "Classical"], 6000, True,
     "Four-piece string ensemble for weddings and corporate shows."),
    ("Beatbox Ben", "ben@musika.ph", "Davao", ["Beatbox", "Hip-hop"], 2000, False,
     "Two-time Davao beatbox champ. Loops and live percussion."),
    ("DJ Cebuana Cheche", "cheche@musika.ph", "Cagayan de Oro", ["EDM", "House"], 3800, True,
     "Open-format DJ. House nights and bar gigs."),
    ("Remix Rey", "rey@musika.ph", "Davao", ["Producer", "Hip-hop"], 5500, True,
     "Producer and mixer. OPM, rap collabs and mastering."),
]
CLIENTS: list[tuple[str, str, str]] = [
    ("Sunset Bar", "sunset@bar.ph", "Makati"),
    ("Cebu Beats Club", "club@cebubeats.ph", "Cebu"),
]
RECRUITERS: list[tuple[str, str, str]] = [
    ("Star Label PH", "star@label.ph", "Quezon City"),
    ("OPM Records", "opm@records.ph", "Quezon City"),
]


def _clear_uploads() -> None:
    """Delete every uploaded profile photo (used when reseeding)."""
    import shutil

    from app.core.uploads import photos_root

    root = photos_root()
    if not root.is_dir():
        return
    for item in root.iterdir():
        try:
            if item.is_dir():
                shutil.rmtree(item, ignore_errors=True)
            else:
                item.unlink()
        except OSError:
            pass


async def seed(force: bool) -> None:
    async with SessionMaker() as db:
        count = (await db.execute(select(func.count()).select_from(User))).scalar_one()
        if count and not force:
            print("Seed skipped: users already exist (use --force to reset).")
            return

        if count:
            await db.execute(delete(Review))
            await db.execute(delete(Invite))
            await db.execute(delete(Application))
            await db.execute(delete(Gig))
            await db.execute(delete(MusicianProfile))
            await db.execute(delete(User))
            await db.commit()
            # The accounts are being replaced, so their user ids change and
            # any uploaded photo would be left behind with nothing pointing
            # at it. Clear the folder too, so a reseed does not quietly fill
            # the disk with orphaned images.
            _clear_uploads()

        password_hash = hash_password("password123")
        people: dict[str, User] = {}

        for name, email, location, *_rest in MUSICIANS:
            people[email] = User(
                role="musician", name=name, email=email,
                password_hash=password_hash, location=location,
            )
            db.add(people[email])
        for name, email, location in CLIENTS:
            people[email] = User(
                role="client", name=name, email=email,
                password_hash=password_hash, location=location,
            )
            db.add(people[email])
        for name, email, location in RECRUITERS:
            people[email] = User(
                role="recruiter", name=name, email=email,
                password_hash=password_hash, location=location,
            )
            db.add(people[email])
        await db.flush()

        for name, email, _loc, genres, rate, available, bio in MUSICIANS:
            db.add(MusicianProfile(
                user_id=people[email].id,
                genres=genres,
                bio=bio,
                rate_min=Decimal(str(rate)),
                available=available,
                demo_link="https://youtube.com/@musika-demo",
            ))

        def gig(client_email: str, title: str, genre: str, location: str,
                when: date, budget: int, description: str, status: str = "open") -> Gig:
            return Gig(
                client_id=people[client_email].id,
                title=title,
                genre_needed=genre,
                location=location,
                date=when,
                budget=Decimal(str(budget)),
                description=description,
                status=status,
            )

        gigs = {
            "g1": gig("sunset@bar.ph", "Friday Night Acoustic Set", "Acoustic", "Makati",
                      TODAY + timedelta(days=7), 5000, "Two-hour acoustic set, own guitar. PA provided."),
            "g2": gig("star@label.ph", "Session Vocalist for Recording", "Pop", "Quezon City",
                      TODAY + timedelta(days=14), 8000, "Vocalist for a single demo. Studio time paid."),
            "g3": gig("sunset@bar.ph", "Wedding Reception Band", "Band", "Alabang",
                      TODAY + timedelta(days=21), 15000, "Four-piece band, three sets, soundcheck 3PM."),
            "g4": gig("club@cebubeats.ph", "Friday Beats DJ Night", "EDM", "Cebu",
                      TODAY + timedelta(days=10), 6000, "Headline DJ slot, guest list covered."),
            "g5": gig("club@cebubeats.ph", "Lounge Guitarist Weekends", "Guitar", "Cebu",
                      TODAY + timedelta(days=3), 4000, "Weekend lounge sets: smooth jazz and acoustic.", "booked"),
            "g6": gig("opm@records.ph", "OPM EP Session - Producer", "Producer", "Cebu",
                      TODAY - timedelta(days=30), 12000, "Producing a five-track OPM EP.", "completed"),
        }
        for row in gigs.values():
            db.add(row)
        await db.flush()

        applications = [
            Application(gig_id=gigs["g1"].id, musician_id=people["luna@musika.ph"].id,
                        message="Hi! I play acoustic sets weekly around Manila.", demo_link="https://youtube.com/@musika-demo"),
            Application(gig_id=gigs["g1"].id, musician_id=people["aria@musika.ph"].id,
                        message="I can do acoustic-pop vocals with guitar backline.", demo_link="https://youtube.com/@musika-demo"),
            Application(gig_id=gigs["g2"].id, musician_id=people["aria@musika.ph"].id,
                        message="Session vocals are my specialty.", demo_link="https://youtube.com/@musika-demo"),
            Application(gig_id=gigs["g4"].id, musician_id=people["kiko@musika.ph"].id,
                        message="Booked Fridays all over Cebu, ready for Friday Beats.", demo_link="https://youtube.com/@musika-demo"),
            Application(gig_id=gigs["g5"].id, musician_id=people["marco@musika.ph"].id,
                        message="Fingerstyle lounge sets available.", status="accepted"),
            Application(gig_id=gigs["g6"].id, musician_id=people["rey@musika.ph"].id,
                        message="Producer portfolio: three OPM EPs.", status="accepted"),
        ]
        invites = [
            Invite(recruiter_id=people["star@label.ph"].id, musician_id=people["luna@musika.ph"].id,
                   message="We want you for our label showcase in November."),
            Invite(recruiter_id=people["star@label.ph"].id, musician_id=people["aria@musika.ph"].id,
                   message="Audition invite: recording deal track."),
            Invite(recruiter_id=people["opm@records.ph"].id, musician_id=people["rey@musika.ph"].id,
                   message="Join our producer pool."),
            Invite(recruiter_id=people["sunset@bar.ph"].id, musician_id=people["marco@musika.ph"].id,
                   message="Monthly acoustic Fridays?"),
        ]
        reviews = [
            Review(to_user_id=people["marco@musika.ph"].id, from_user_id=people["club@cebubeats.ph"].id,
                   gig_id=gigs["g5"].id, rating=5,
                   comment="Smooth sets and easy to work with. Patrons loved him."),
            Review(to_user_id=people["rey@musika.ph"].id, from_user_id=people["opm@records.ph"].id,
                   gig_id=gigs["g6"].id, rating=4,
                   comment="Great production instincts. Delivered ahead of schedule."),
        ]

        for row in applications + invites + reviews:
            db.add(row)
        await db.commit()

    print("Seed complete.")
    print("Logins (password: password123):")
    for musician in MUSICIANS:
        print(f"  {musician[1]:<28} musician  {musician[0]}")
    for client in CLIENTS:
        print(f"  {client[1]:<28} client    {client[0]}")
    for recruiter in RECRUITERS:
        print(f"  {recruiter[1]:<28} recruiter {recruiter[0]}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Seed the Musika demo database.")
    parser.add_argument("--force", action="store_true", help="Wipe existing rows before seeding.")
    args = parser.parse_args()
    asyncio.run(seed(args.force))


if __name__ == "__main__":
    main()
