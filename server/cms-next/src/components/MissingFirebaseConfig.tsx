/** Affiché tant que `.env.local` n'est pas renseigné (sinon la page resterait blanche ou planterait, la raison n'étant que dans la console). */
export function MissingFirebaseConfig() {
  return (
    <div className="flex min-h-screen flex-col items-center justify-center gap-3 p-8 text-center">
      <h1 className="font-display text-2xl font-bold text-text">Configuration Firebase manquante</h1>
      <p className="text-text-secondary">
        Copiez <code>.env.local.example</code> en <code>.env.local</code> et renseignez l&apos;application web Firebase (voir le README).
      </p>
    </div>
  );
}
