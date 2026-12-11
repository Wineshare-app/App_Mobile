# flutter_stripe arrive en dépendance indirecte du paquet de base (Package-Core) alors que Stripe n'est plus utilisé
# (retiré du serveur le 21/10) : R8 échoue sur ces classes de provisionnement push, absentes du paquet.
# Règle générée par Gradle (build/app/outputs/mapping/release/missing_rules.txt).
-dontwarn com.stripe.android.pushProvisioning.**

# google_sign_in (Play Services Auth) : sans ces règles, R8 peut stripper/renommer les classes lues par réflexion
# par le SDK (GoogleSignInAccount, Status...), ce qui casse silencieusement la connexion/création de compte Google
# en release uniquement (l'erreur est aussi avalée côté Dart dans kosmos_auth, donc rien ne remonte).
-keep class com.google.android.gms.auth.** { *; }
-keep class com.google.android.gms.common.** { *; }
