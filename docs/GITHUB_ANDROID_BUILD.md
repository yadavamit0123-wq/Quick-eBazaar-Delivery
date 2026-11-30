# GitHub Actions — signed APK & AAB (Quick eBazaar Delivery)

Workflow: `.github/workflows/android-build.yml`  
Package: `com.pt.quickebazaardelivery`  

Use the same four GitHub secrets as the customer app (`ANDROID_KEYSTORE_*`, `prt.jks` base64).  
See `Quick-eBazaar/docs/GITHUB_ANDROID_BUILD.md` for full steps.

Artifacts: `quickebazaar-delivery-release-aab`, `quickebazaar-delivery-release-apk`.