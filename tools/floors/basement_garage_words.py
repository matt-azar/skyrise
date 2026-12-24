"""The garage's notes and signs, for basement_garage.py. Writes data/documents/basement_garage.json."""
import json
from pathlib import Path

WORDS = {
    "booth": {"name": "The booth's book", "style": "letter", "size": [.2, .27], "pages": [
        [{"title": "Booth rules"}, {"line": True}, {"text": "1. Every car gets a ticket."}, {"text": "2. Every key gets its own hook."}, {"text": "3. Raise the arm by hand if the ticket machine is out of paper."}, {"text": "4. When the shutter is down, the garage is closed to the street."}, {"gap": 10}, {"hand": "Shutter motor reported December 12. No date for the repair yet."}],
        [{"title": "Cars that still run"}, {"line": True}, {"columns": [["Bay 12", "Yellow import", "Key on the board"], ["Bay 23", "Pink pickup", "Key on the board"], ["Street", "The old cab", "Key in the visor"], ["Table", "The raffle car", "Key in it"]]}, {"gap": 14}, {"hand": "Bays 12 and 23 are on the lower deck. Hang the key back up afterward."}],
        [{"title": "The lap"}, {"line": True}, {"text": "Start at the bell hose. Go down the west ramp, across the lower deck and up the east ramp. The time stops at the hose."}, {"gap": 10}, {"hand": "Not while customers are on the ramps. - Sal"}]]},
    "watch": {"name": "The night log", "style": "typed", "size": [.21, .28], "pages": [
        [{"title": "Night log, Monday"}, {"line": True}, {"text": "11:00  All quiet."}, {"text": "12:00  All quiet."}, {"text": "1:00  Black sedan in bay 107, B2."}, {"text": "1:10  Checked the bay on foot. There was no car in it."}, {"text": "1:20  The sedan is still on the bay 107 camera. Asked for the camera to be repaired."}, {"text": "2:00  All quiet."}],
        [{"title": "Night log, Friday"}, {"line": True}, {"text": "11:00  All quiet."}, {"text": "11:30  The bay 107 camera was tested on Tuesday. No fault found."}, {"text": "12:00  All quiet."}, {"text": "1:00  Black sedan in bay 107. Checked the bay. It was empty."}, {"text": "2:00  All quiet."}, {"text": "3:00  Replaced the flashlight batteries."}]]},
    "rota": {"name": "Attendants' rota", "style": "plain", "size": [.3, .4], "pages": [
        [{"title": "This week"}, {"line": True}, {"columns": [["Mon", "Sal", "Moe"], ["Tue", "Sal", "Big Dennis"], ["Wed", "Moe", "Big Dennis"], ["Thu", "Moe", "Big Dennis"], ["Fri", "Sal", "Moe"], ["Sat", "Sal", "Big Dennis"], ["Sun", "Closed", ""]]}, {"gap": 14}, {"hand": "Moe and I are trading Friday for Saturday. - Big Dennis"}]]},
    "lounge": {"name": "A note on the table", "style": "note", "size": [.13, .13], "pages": [
        [{"hand": "Who had the car in 41 out last night? Please write it in the key book."}, {"gap": 8}, {"hand": "Not me. - Moe"}, {"hand": "Not me. It needs a battery. - Sal"}]]},
    "lost": {"name": "Lost car report", "style": "typed", "size": [.21, .28], "pages": [
        [{"title": "Lost car report"}, {"line": True}, {"columns": [["Make", "Halcyon sedan"], ["Color", "Dark green"], ["Bay", "Not sure"], ["Level", "B1"], ["Last seen", "Monday, 8:40"]]}, {"gap": 12}, {"stamp": "FOUND"}, {"gap": 8}, {"hand": "B2, bay 66. Owner called."}]]},
    "notice": {"name": "Notice", "style": "plain", "size": [.4, .5], "paper": "e0a53a", "ink": "3a2015", "accent": "7d3b1c", "pages": [
        [{"title": "Before you report a lost car"}, {"line": True}, {"text": "Check your ticket for the bay number."}, {"text": "Look on both decks."}, {"text": "Then ask the attendant."}]]},
    "ledger": {"name": "Storage ledger", "style": "letter", "size": [.22, .3], "pages": [
        [{"title": "Stored by the year"}, {"line": True}, {"columns": [["1", "Sedan", "Paid to 1971"], ["2", "Chairs, no car", "Paid to 1980"], ["3", "Coupe, 4 miles", "Paid to 1999"], ["4", "Coupe", "Paid to 1978"]]}, {"gap": 12}, {"hand": "No. 3 is paid by mail each April. There is no return address on the envelope."}]]},
    "order": {"name": "Work order", "style": "typed", "size": [.21, .28], "pages": [
        [{"title": "Work order 1177"}, {"line": True}, {"columns": [["Car", "Blue sedan, on the hoist"], ["Complaint", "Pulls to the left"], ["Found", "Alignment is good"], ["Done", "Oil change started"]]}, {"gap": 10}, {"hand": "Test drive showed the same pull. Check the left front brake next."}]]},
    "parts": {"name": "Parts on order", "style": "note", "size": [.14, .18], "pages": [
        [{"hand": "Fan belts, 3"}, {"hand": "Plugs, 12"}, {"hand": "Left fender, any"}, {"hand": "Oil filters, 6"}, {"gap": 8}, {"hand": "Ordered Monday"}]]},
    "nook": {"name": "A note under the radio", "style": "letter", "size": [.15, .2], "pages": [
        [{"hand": "I keep the chair here because the radio gets a signal in this corner."}, {"gap": 6}, {"hand": "Please put it back if you move it."}, {"gap": 6}, {"hand": "Moe"}]]},
    "stable": {"name": "An old card", "style": "letter", "size": [.24, .3], "paper": "c9b48a", "pages": [
        [{"title": "Livery"}, {"small": "Horses boarded by the week"}, {"line": True}, {"text": "The hoist is for feed and carriages. Horses use the ramp."}, {"text": "Feed is at six in the morning and six in the evening."}, {"gap": 10}, {"small": "1887"}]]},
    "fan": {"name": "Notice", "style": "plain", "size": [.3, .24], "pages": [
        [{"title": "Exhaust fan"}, {"line": True}, {"text": "Runs whenever the garage is open. Do not switch off."}]]},
}


def write():
    path = Path(__file__).resolve().parents[2] / "data/documents/basement_garage.json"
    path.write_text(json.dumps(WORDS, indent=2, ensure_ascii=False) + "\n")
