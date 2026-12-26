export interface Grade {
  id: string;
  name: string;
  /** Salaire indicatif : aucun versement. */
  salary: number;
}

export interface Job {
  id: string;
  name: string;
  description: string;
  /** null = illimité */
  maxPlayers: number | null;
  members: number;
  grades: Grade[];
  /** Simulation : en jeu, seul le serveur décide de l'accès. */
  restriction: string | null;
}

/** Pas d'identité joueur ni de grade : le serveur les détermine. */
export interface JobChangeRequest {
  jobId: string;
}

export type JobChangeError = "unknown_job" | "job_full" | "access_denied";

export type JobChangeResult =
  | { ok: true; jobId: string }
  | { ok: false; error: JobChangeError };
