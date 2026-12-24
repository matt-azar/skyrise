"""The garage's notes and signs, for basement_garage.py. Writes data/documents/basement_garage.json."""
import json
from pathlib import Path

WORDS = {
    "booth": {"name": "The booth's book", "style": "letter", "size": [.2, .27], "pages": [
        [{"title": "Booth rules"}, {"line": True}, {"text": "1. Every car gets a ticket."}, {"text": "2. Every key gets its own hook."}, {"text": "3. The arm goes up for anybody who asks politely."}, {"text": "4. If the shutter is down, tell them tomorrow."}, {"gap": 10}, {"hand": "It has always been down. I always say tomorrow."}],
        [{"title": "Cars that still run"}, {"line": True}, {"columns": [["Bay 12", "Yellow import", "Key on the board"], ["Bay 23", "Pink pickup", "Key on the board"], ["Street", "The old cab", "Key in the visor"], ["Table", "The raffle car", "Key in it"]]}, {"gap": 14}, {"hand": "Twelve and 23 are on the lower deck. If you take one out, bring it home."}],
        [{"title": "The lap"}, {"line": True}, {"text": "Ring the hose. Down the west ramp, across the bottom, up the east ramp, ring it again."}, {"gap": 10}, {"hand": "Management says there is no lap."}, {"hand": "Management's best is 52.1."}]]},
    "watch": {"name": "The night log", "style": "typed", "size": [.21, .28], "pages": [
        [{"title": "Night log"}, {"line": True}, {"columns": [["11:00", "All quiet."], ["12:00", "All quiet."], ["1:00", "Car in the corner bay, B2. Black."], ["1:10", "Went down. Bay is empty."], ["1:15", "Came up. Car is on the screen."], ["2:00", "All quiet."]]}],
        [{"title": "Night log"}, {"line": True}, {"columns": [["1:00", "Black car again."], ["1:10", "Took a chair down and sat in the bay."], ["1:40", "Nothing. Cold."], ["1:45", "Looked at the tape."]]}, {"gap": 12}, {"text": "On the tape I am sitting in the back seat."}]]},
    "rota": {"name": "Attendants' rota", "style": "plain", "size": [.3, .4], "pages": [
        [{"title": "This week"}, {"line": True}, {"columns": [["Mon", "Sal", "Moe"], ["Tue", "Sal", "Big Dennis"], ["Wed", "Moe", "Big Dennis"], ["Thu", "Ivy", ""], ["Fri", "Sal", "Moe"], ["Sat", "Ivy", ""], ["Sun", "Nobody", "Nobody"]]}, {"gap": 14}, {"hand": "Who is on with Nobody? - Sal"}, {"hand": "He's very good. - Moe"}]]},
    "lounge": {"name": "A note on the table", "style": "note", "size": [.13, .13], "pages": [
        [{"hand": "Fellas - the fins in 41 was warm when I came on. Which one of you had it out?"}, {"gap": 8}, {"hand": "Not me. Battery's flat. - M"}, {"hand": "Not me. No gas in it. - S"}]]},
    "lost": {"name": "Lost car report", "style": "typed", "size": [.21, .28], "pages": [
        [{"title": "Lost car report"}, {"line": True}, {"columns": [["Make", "I would know it"], ["Color", "It was dark"], ["Bay", "Near a column"], ["Level", "This one"], ["Last seen", "When I left it"]]}, {"gap": 12}, {"stamp": "FOUND"}, {"gap": 8}, {"hand": "Owner not found."}]]},
    "notice": {"name": "Notice", "style": "plain", "size": [.4, .5], "paper": "e0a53a", "ink": "3a2015", "accent": "7d3b1c", "pages": [
        [{"title": "Before you say it is stolen"}, {"line": True}, {"text": "Is it on the other deck?"}, {"text": "Is it behind the column?"}, {"text": "Did you come by train?"}]]},
    "ledger": {"name": "Storage ledger", "style": "letter", "size": [.22, .3], "pages": [
        [{"title": "Stored by the year"}, {"line": True}, {"columns": [["1", "Sedan", "Paid to 1971"], ["2", "Not a car", "Paid to 1980"], ["3", "Coupe, 4 miles", "Paid forever"], ["4", "Coupe", "Do not wash"]]}, {"gap": 12}, {"hand": "No. 3 pays by mail each spring. There is no return address, only a street that used to run through here."}]]},
    "order": {"name": "Work order", "style": "typed", "size": [.21, .28], "pages": [
        [{"title": "Work order 1177"}, {"line": True}, {"columns": [["Car", "Blue sedan, on the hoist"], ["Complaint", "Pulls to the left"], ["Found", "Nothing"], ["Done", "Drained the oil. Looked at it."]]}, {"gap": 10}, {"hand": "Pulls toward the elevator, whichever way it is parked. Told him it is a feature."}]]},
    "parts": {"name": "Parts on order", "style": "note", "size": [.14, .18], "pages": [
        [{"hand": "Fan belts, 3"}, {"hand": "Plugs, 12"}, {"hand": "Left fender, any"}, {"hand": "Horseshoes, 4 ??"}, {"gap": 8}, {"hand": "Who keeps writing this on my list"}]]},
    "nook": {"name": "A note under the radio", "style": "letter", "size": [.15, .2], "pages": [
        [{"hand": "If you found the chair, sit in it."}, {"gap": 6}, {"hand": "You hear every car that comes down. After a while you know them by their tires."}, {"gap": 6}, {"hand": "There is one that only ever comes down."}]]},
    "stable": {"name": "An old card", "style": "letter", "size": [.24, .3], "paper": "c9b48a", "pages": [
        [{"title": "Livery"}, {"small": "Horses boarded by the week"}, {"line": True}, {"text": "The hoist is for feed and carriages. Horses are to use the ramp."}, {"text": "They will not go near the hoist. Do not make them."}, {"gap": 10}, {"small": "1887"}]]},
    "fan": {"name": "Notice", "style": "plain", "size": [.3, .24], "pages": [
        [{"title": "Exhaust fan"}, {"line": True}, {"text": "Takes the bad air out."}, {"hand": "Out where?"}]]},
}


def write():
    path = Path(__file__).resolve().parents[2] / "data/documents/basement_garage.json"
    path.write_text(json.dumps(WORDS, indent=2, ensure_ascii=False) + "\n")
