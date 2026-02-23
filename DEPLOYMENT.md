# Deployment Guide

## Live URLs
- **Frontend:** https://stock-portfolio-tracker-40279.web.app
- **Backend API:** https://stock-portfolio-tracker-production-e6f2.up.railway.app
- **API Docs:** https://stock-portfolio-tracker-production-e6f2.up.railway.app/docs
- **GitHub Repo:** https://github.com/raghu-2515/stock-portfolio-tracker

---

## When You Change Backend Code (Python/FastAPI)

Railway auto-deploys on every push to GitHub. No manual Railway steps needed.

```bash
# 1. Stage your changes
git add .

# 2. Commit with a message describing what changed
git commit -m "describe your change here"

# 3. Push to GitHub — Railway auto-deploys within ~2 minutes
git push
```

**To verify the deploy succeeded:**
- Open the Railway dashboard → your project → Deployments tab
- Or visit: https://stock-portfolio-tracker-production-e6f2.up.railway.app/health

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
./deploy.sh https://stock-portfolio-tracker-production-e6f2.up.railway.app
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

# 2. Push to GitHub (triggers Railway backend redeploy automatically)
git push

# 3. Build and deploy frontend to Firebase
./deploy.sh https://stock-portfolio-tracker-production-e6f2.up.railway.app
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
```

---

## Troubleshooting

**Railway deploy failed:**
- Go to railway.app → your project → Deployments → click failed deploy → read Build Logs
- Fix the error, then: `git add . && git commit -m "fix" && git push`

**Firebase deploy failed:**
- Make sure you're logged in: `firebase login`
- Make sure the build succeeded: check for errors after `flutter build web`
- Check project ID in `.firebaserc` matches your Firebase project

**App shows old version after deploy:**
- Hard refresh: Cmd+Shift+R (Mac) or Ctrl+Shift+R (Windows)
- Firebase CDN can take 1-2 minutes to propagate

**Backend not responding:**
- Check health: https://stock-portfolio-tracker-production-e6f2.up.railway.app/health
- Railway free tier may take ~10 seconds to wake up if idle
- Check Railway dashboard for any crashed deployments
