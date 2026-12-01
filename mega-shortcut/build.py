#!/usr/bin/env python3
"""Generate a native Apple Shortcuts GUI for the user's 106 ShrubLibrary sources."""
import plistlib
import sys
import uuid
from pathlib import Path
from urllib.parse import quote

HERE = Path(__file__).resolve().parent
SOURCES = [s.strip() for s in (HERE / "sources.txt").read_text().splitlines() if s.strip()]
assert len(SOURCES) == 106, f"Expected 106 sources, got {len(SOURCES)}"
assert len(set(SOURCES)) == len(SOURCES), "Source list contains duplicates"
assert all(s.startswith("https://") for s in SOURCES)
ACTIONS = []


def action(identifier, params=None):
    ACTIONS.append({
        "WFWorkflowActionIdentifier": "is.workflow.actions." + identifier,
        "WFWorkflowActionParameters": params or {},
    })


def menu(prompt, choices, handlers):
    if len(choices) != len(handlers):
        raise ValueError("Every menu option must have a handler")
    group = str(uuid.uuid4())
    action("choosefrommenu", {
        "GroupingIdentifier": group,
        "WFControlFlowMode": 0,
        "WFMenuPrompt": prompt,
        "WFMenuItems": choices,
    })
    for label, callback in zip(choices, handlers):
        action("choosefrommenu", {
            "GroupingIdentifier": group,
            "WFControlFlowMode": 1,
            "WFMenuItemTitle": label,
        })
        callback()
    action("choosefrommenu", {
        "GroupingIdentifier": group,
        "WFControlFlowMode": 2,
    })


def launch(installer, urls):
    text = installer + "\n" + "\n".join(urls)
    url = ("shortcuts://run-shortcut?name=iOS%20Hub%20Source%20Import"
           "&input=text&text=" + quote(text, safe=""))
    if len(urls) == 1:
        schemes = {"livecontainer": "livecontainer://source?url=", "sidestore": "sidestore://source?url=", "altstore": "altstore://source?url="}
        if installer in schemes:
            url = schemes[installer] + quote(urls[0], safe="")
    action("url", {"WFURLActionURL": url})
    action("openurl", {"WFInput": url})



def installer_menu(installer):
    def batches():
        groups = [SOURCES[i:i + 10] for i in range(0, len(SOURCES), 10)]
        labels = [f"Batch {i + 1} • {i*10+1}–{min((i+1)*10, len(SOURCES))}"
                  for i in range(len(groups))]
        menu("Choose a source batch", labels,
             [(lambda items=items: launch(installer, items)) for items in groups])

    def individual():
        labels = [f"{i}. {url}" for i, url in enumerate(SOURCES, 1)]
        menu("Choose one repository", labels,
             [(lambda url=url: launch(installer, [url])) for url in SOURCES])

    menu("Import mode", ["All repositories", "Import in batches", "Individual repository"],
         [lambda: launch(installer, SOURCES), batches, individual])


def information():
    action("showalert", {
        "WFAlertActionTitle": "ShrubLibrary Edition",
        "WFAlertActionMessage":
            "106 repositories. Requires the separate iOS Hub Source Import shortcut."
            " Links are from your backup and have not been safety-checked.",
    })


names = ["LiveContainer", "SideStore", "AltStore", "Feather", "Library information"]
handlers = [
    lambda installer=installer: installer_menu(installer)
    for installer in ["livecontainer", "sidestore", "altstore", "feather"]
] + [information]
menu("Mega Source Importer • 106 repositories", names, handlers)

workflow = {
    "WFWorkflowActions": ACTIONS,
    "WFWorkflowClientVersion": "2600.0",
    "WFWorkflowIcon": {
        "WFWorkflowIconGlyphNumber": 59511,
        "WFWorkflowIconStartColor": 2071128575,
    },
    "WFWorkflowImportQuestions": [],
    "WFWorkflowInputContentItemClasses": [],
    "WFWorkflowMinimumClientVersion": 900,
    "WFWorkflowMinimumClientVersionString": "900",
    "WFWorkflowTypes": [],
}

dest = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / "Mega Source Importer.shortcut"
dest.parent.mkdir(parents=True, exist_ok=True)
dest.write_bytes(plistlib.dumps(workflow, fmt=plistlib.FMT_BINARY))
validated = plistlib.loads(dest.read_bytes())
assert len(validated["WFWorkflowActions"]) == 1456, len(validated["WFWorkflowActions"])
print(f"Created {dest} ({dest.stat().st_size} bytes; {len(ACTIONS)} native actions)")
