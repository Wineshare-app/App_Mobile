import { useCallback, useMemo } from "react";
import type { FirebaseApp } from "firebase/app";
import { connectAuthEmulator, getAuth } from "firebase/auth";
import { connectFirestoreEmulator, getFirestore } from "firebase/firestore";
import { connectStorageEmulator, getStorage } from "firebase/storage";

import {
    AppBar,
    type Authenticator,
    CircularProgressCenter,
    Drawer,
    FireCMS,
    FireCMSi18nProvider,
    ModeControllerProvider,
    NavigationRoutes,
    Scaffold,
    SideDialogs,
    SnackbarProvider,
    useBuildLocalConfigurationPersistence,
    useBuildModeController,
    useBuildNavigationController,
    useValidateAuthenticator
} from "@firecms/core";
import {
    type FirebaseAuthController,
    FirebaseLoginView,
    type FirebaseSignInProvider,
    type FirebaseUserWrapper,
    useFirebaseAuthController,
    useFirebaseStorageSource,
    useFirestoreDelegate,
    useInitialiseFirebase
} from "@firecms/firebase";
import { CenteredView } from "@firecms/ui";

import { articlesCollection } from "./collections/articles.ts";
import { allEstablishmentsCollection, partnerEstablishmentsCollection, premiumEstablishmentsCollection } from "./collections/establishments.ts";
import { partnerEventsCollection } from "./collections/events.ts";
import { kybCollection } from "./collections/kyb.ts";
import { proWaitlistCollection } from "./collections/pro_waitlist.ts";
import { usersCollection } from "./collections/users.ts";
import { Dashboard } from "./Dashboard";
import { firebaseConfig } from "./firebase_config.ts";
import { isAdminClaims } from "./lib/admin.ts";

const LOCALE = "fr";
/** Google d'abord (compte Google du développeur ou du client), e-mail et mot de passe en second. Dans les deux cas, seul le claim `admin` ouvre le back-office. */
const SIGN_IN: FirebaseSignInProvider[] = ["google.com", "password"];

/** `npm run dev:emulators` (mode `emulator`, `.env.emulator`) : le CMS parle aux émulateurs locaux, jamais à la production. Absent des builds de production. */
const USE_EMULATORS = import.meta.env.VITE_USE_EMULATORS === "true";
const connectEmulators = (_config: object, app: FirebaseApp) => {
    if (!USE_EMULATORS) return;
    connectAuthEmulator(getAuth(app), "http://127.0.0.1:9099", { disableWarnings: true });
    connectFirestoreEmulator(getFirestore(app), "127.0.0.1", 8080);
    connectStorageEmulator(getStorage(app), "127.0.0.1", 9199);
};

/** Affiché tant que `cms/.env` n'est pas renseigné (sinon la page resterait blanche, la raison n'étant que dans la console). */
const isConfigured = (config: Record<string, string>) => Boolean(config.apiKey) && Boolean(config.projectId) && Boolean(config.appId);

function MissingConfig() {
    return (
        <div className="flex flex-col items-center justify-center min-h-screen gap-3 p-8 text-center">
            <h1 className="text-2xl font-bold">Configuration Firebase manquante</h1>
            <p>Copiez <code>cms/.env.example</code> en <code>cms/.env</code> et renseignez l'application web Firebase (voir <code>cms/README.md</code>).</p>
        </div>
    );
}

export default function App() {
    if (!isConfigured(firebaseConfig)) return <MissingConfig/>;
    return <Cms/>;
}

function Cms() {
    // Seuls les comptes portant le claim `admin: true` entrent. Le claim est relu à chaque connexion (`true` force le rafraîchissement du
    // jeton : un claim posé à l'instant est pris en compte). La vraie barrière reste dans les règles Firestore et Storage.
    const authenticator: Authenticator<FirebaseUserWrapper> = useCallback(async ({ user }) => {
        const token = await user?.firebaseUser?.getIdTokenResult(true);
        if (!isAdminClaims(token?.claims)) throw new Error("Accès réservé aux administrateurs de WineShare.");
        return true;
    }, []);

    const collections = useMemo(() => [
        partnerEstablishmentsCollection,
        premiumEstablishmentsCollection,
        allEstablishmentsCollection,
        partnerEventsCollection,
        articlesCollection,
        usersCollection,
        kybCollection,
        proWaitlistCollection
    ], []);

    const { firebaseApp, firebaseConfigLoading, configError } = useInitialiseFirebase({ firebaseConfig, onFirebaseInit: connectEmulators });

    const modeController = useBuildModeController();
    const authController: FirebaseAuthController = useFirebaseAuthController({ firebaseApp, signInOptions: SIGN_IN });
    const userConfigPersistence = useBuildLocalConfigurationPersistence();
    const firestoreDelegate = useFirestoreDelegate({ firebaseApp });
    const storageSource = useFirebaseStorageSource({ firebaseApp });

    const { authLoading, canAccessMainView, notAllowedError } = useValidateAuthenticator({
        authController,
        authenticator,
        dataSourceDelegate: firestoreDelegate,
        storageSource
    });

    const navigationController = useBuildNavigationController({
        disabled: authLoading,
        collections,
        authController,
        dataSourceDelegate: firestoreDelegate
    });

    if (firebaseConfigLoading || !firebaseApp) return <CircularProgressCenter/>;
    if (configError) return <CenteredView>{configError}</CenteredView>;

    return (
        <FireCMSi18nProvider locale={LOCALE}>
            <SnackbarProvider>
                <ModeControllerProvider value={modeController}>
                    <FireCMS
                        navigationController={navigationController}
                        authController={authController}
                        userConfigPersistence={userConfigPersistence}
                        dataSourceDelegate={firestoreDelegate}
                        storageSource={storageSource}
                        locale={LOCALE}
                    >
                        {({ loading }) => {
                            if (loading || authLoading) return <CircularProgressCenter size="large"/>;
                            if (!canAccessMainView) {
                                return <FirebaseLoginView authController={authController}
                                                          firebaseApp={firebaseApp}
                                                          signInOptions={SIGN_IN}
                                                          disableSignupScreen
                                                          notAllowedError={notAllowedError}/>;
                            }
                            return (
                                <Scaffold autoOpenDrawer={false}>
                                    <AppBar title="WineShare — Back-office"/>
                                    <Drawer/>
                                    <NavigationRoutes homePage={<Dashboard firebaseApp={firebaseApp}/>}/>
                                    <SideDialogs/>
                                </Scaffold>
                            );
                        }}
                    </FireCMS>
                </ModeControllerProvider>
            </SnackbarProvider>
        </FireCMSi18nProvider>
    );
}
