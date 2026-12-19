# Forecast Lab (iPhone app)

Football 1X2 forecast tracker: turn expected goals into H/D/A probabilities (Poisson + Dixon-Coles),
strip the margin from bookmaker odds, check edge and quarter Kelly, lock forecasts, score them
with RPS against the market, and export the log as CSV.

## Get the .ipa
1. Create a new GitHub repo and upload everything in this folder (keep the `.github` folder).
2. Open the repo's **Actions** tab, choose **Build IPA**, press **Run workflow**.
3. When it finishes, open the run and download the **ForecastLab-ipa** artifact (a zip containing ForecastLab.ipa).

## Install on iPhone (no Mac)
Use Sideloadly (Windows/Mac) or AltStore with a free Apple ID. The IPA is unsigned; those tools sign it for you.
Free Apple IDs expire after 7 days, so re-install weekly. Turn on Developer Mode on the iPhone if asked.

## Import from the Python model
In the app: Log tab, then **Import**, then pick `forecast_log.csv` (save it to the Files app first, e.g. via AirDrop or iCloud Drive).
New forecasts are added, results are filled in for forecasts that have none, and existing probabilities are never changed.
Rows need market odds (OddsH, OddsD, OddsA filled in fixtures.csv before running `predict`), otherwise they are skipped.
Re-import after running `python football_forecaster.py score` to bring results in. `sample_forecast_log.csv` shows the format.
