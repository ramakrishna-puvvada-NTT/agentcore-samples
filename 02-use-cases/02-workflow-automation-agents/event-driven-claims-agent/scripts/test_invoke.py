#!/usr/bin/env python3
"""One bounded IAM Runtime invocation; output is not a persistence assertion.

<<<<<<< HEAD
Usage:
    python3 scripts/test_invoke.py --region eu-west-1
    python3 scripts/test_invoke.py --region eu-west-1 --prompt 'Your claim text here'
=======
CLI equivalent: agentcore invoke --runtime claimsagent --target dev --payload '{"prompt":"..."}'
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
"""

import argparse

from cloud_checks import context
from test_e2e import invoke


def main():
<<<<<<< HEAD
    parser = argparse.ArgumentParser(description="Invoke Claims Agent with SigV4")
    parser.add_argument("--region", default="eu-west-1")
    parser.add_argument(
        "--prompt",
        default="I need to file a claim. My policy is POL-12345. Fender bender yesterday, $2000 damage.",
    )
=======
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--allow-cloud", action="store_true")
    parser.add_argument("--prompt", required=True)
>>>>>>> 1e9aed55206960ddf9fddf962888efbfce2a1cdc
    args = parser.parse_args()
    if not args.allow_cloud:
        parser.error("Explicit --allow-cloud required; this calls models")
    _, session, outputs = context()
    print(invoke(session, outputs["RuntimeArn"], args.prompt))


if __name__ == "__main__":
    main()
