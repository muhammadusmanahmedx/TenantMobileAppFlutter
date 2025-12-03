## Automatically generated keep/dontwarn rules for R8 warnings
# See build/app/outputs/mapping/release/missing_rules.txt for details

# Suppress warnings about missing push provisioning classes from Stripe SDK
-dontwarn com.stripe.android.pushProvisioning.PushProvisioningActivity$g
-dontwarn com.stripe.android.pushProvisioning.PushProvisioningActivityStarter$Args
-dontwarn com.stripe.android.pushProvisioning.PushProvisioningActivityStarter$Error
-dontwarn com.stripe.android.pushProvisioning.PushProvisioningActivityStarter
-dontwarn com.stripe.android.pushProvisioning.PushProvisioningEphemeralKeyProvider

# Keep Stripe SDK classes used via reflection (if needed)
-keep class com.stripe.** { *; }
