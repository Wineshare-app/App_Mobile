# flutter_stripe arrive en dépendance indirecte du paquet de base (Package-Core) alors que Stripe n'est plus utilisé
# (retiré du serveur le 21/10) : R8 échoue sur ces classes de provisionnement push, absentes du paquet.
# Règle générée par Gradle (build/app/outputs/mapping/release/missing_rules.txt), même défaut que l'app client.
-dontwarn com.stripe.android.pushProvisioning.**
