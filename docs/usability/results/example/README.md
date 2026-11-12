# Example results — NOT real data

These three files show the **shape** of the real result files, with two made-up
participants so you can see what a filled-in file looks like.

**Do not submit these numbers.** They are not from a usability test and must
not appear in the report.

When you are ready, copy them over the empty templates and replace the
contents with your own:

```bash
cd docs/usability/results
copy example\tasks.csv  tasks.csv
copy example\sus.csv    sus.csv
copy example\issues.csv issues.csv
```

Then open the three files and overwrite the rows with your own results.

To check the report script against the example without touching your real
files:

```bash
python scripts/usability_report.py --results-dir docs/usability/results/example
```
