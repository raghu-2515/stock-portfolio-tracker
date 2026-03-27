# Deployment Guide

## Live URLs
- **Frontend:** https://stock-portfolio-tracker-40279.web.app
- **Backend API:** https://stock-portfolio-backend-xdcglzotwq-uc.a.run.app
- **API Docs:** https://stock-portfolio-backend-xdcglzotwq-uc.a.run.app/docs
- **GitHub Repo:** https://github.com/raghu-2515/stock-portfolio-tracker
- **Backend Hosting:** Google Cloud Run (project: stock-portfolio-backend, region: us-central1)

---

## When You Change Backend Code (Python/FastAPI)

Cloud Run requires a manual redeploy after backend changes.

```bash
# 1. Stage your changes
git add .

# 2. Commit with a message describing what changed
git commit -m "describe your change here"

# 3. Push to GitHub
git push

# 4. Redeploy backend to Cloud Run (~2 minutes)
gcloud run deploy stock-portfolio-backend \
  --source ./backend \
  --region us-central1 \
  --allow-unauthenticated \
  --platform managed
```

**To verify the deploy succeeded:**
- Visit: https://stock-portfolio-backend-xdcglzotwq-uc.a.run.app/health

---

## When You Change Frontend Code (Flutter/Dart)

Frontend changes require both a push to GitHub AND a redeploy to Firebase.

```bash
# 1. Stage your changes
git add .

# 2. Commit with a message describing what changed
git commit -m "describe your change here"

# 3. Push to GitHub
git push

# 4. Build and deploy to Firebase (single command)
./deploy.sh https://stock-portfolio-backend-xdcglzotwq-uc.a.run.app
```

**To verify the deploy succeeded:**
- Visit: https://stock-portfolio-tracker-40279.web.app
- Hard refresh the browser (Cmd+Shift+R on Mac) to clear cache

---

## When You Change Both Frontend and Backend

```bash
# 1. Stage and commit everything
git add .
git commit -m "describe your change here"

# 2. Push to GitHub
git push

# 3. Redeploy backend to Cloud Run
gcloud run deploy stock-portfolio-backend \
  --source ./backend \
  --region us-central1 \
  --allow-unauthenticated \
  --platform managed

# 4. Build and deploy frontend to Firebase
./deploy.sh https://stock-portfolio-backend-xdcglzotwq-uc.a.run.app
```

---

## One-Time Setup (only needed on a new machine)

If you're working from a new machine, run these once before deploying:

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Log into Firebase (opens browser)
firebase login

# Install GitHub CLI
brew install gh

# Log into GitHub (opens browser)
gh auth login

# Install Google Cloud SDK
brew install --cask google-cloud-sdk

# Log into Google Cloud (opens browser)
gcloud auth login
gcloud config set project stock-portfolio-backend
```

---

## Troubleshooting

**Cloud Run deploy failed:**
- Check logs: `gcloud run logs read stock-portfolio-backend --region us-central1`
- Fix the error, then re-run the `gcloud run deploy` command above

**Firebase deploy failed:**
- Make sure you're logged in: `firebase login`
- Make sure the build succeeded: check for errors after `flutter build web`
- Check project ID in `.firebaserc` matches your Firebase project

**App shows old version after deploy:**
- Hard refresh: Cmd+Shift+R (Mac) or Ctrl+Shift+R (Windows)
- Firebase CDN can take 1-2 minutes to propagate

**Backend not responding:**
- Check health: https://stock-portfolio-backend-xdcglzotwq-uc.a.run.app/health
- Cloud Run scales to zero — first request after idle may take ~2-3 seconds
- Check logs: `gcloud run logs read stock-portfolio-backend --region us-central1`
