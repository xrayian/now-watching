import json
import os
import sys

import firebase_admin
from firebase_admin import credentials, firestore


def main():
    with open(sys.argv[1]) as f:
        payload = json.load(f)
    app = firebase_admin.initialize_app(credentials.Certificate(json.loads(os.environ["FIREBASE_SERVICE_ACCOUNT"])))
    db = firestore.client(app)
    db.document("catalog/franchises").set({
        "data": json.dumps(payload, ensure_ascii=False, separators=(",", ":")),
        "updatedAt": payload["updatedAt"],
        "count": len(payload["franchises"]),
    })
    print(f"Published {len(payload['franchises'])} franchises to catalog/franchises")


if __name__ == "__main__":
    main()
