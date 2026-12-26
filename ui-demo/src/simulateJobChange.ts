import type { Job, JobChangeRequest, JobChangeResult } from "./types";

/** Remplaçant local du serveur, pour la démonstration uniquement. */
export function simulateJobChange(
  jobs: Job[],
  currentJobId: string | null,
  { jobId }: JobChangeRequest,
): { result: JobChangeResult; jobs: Job[] } {
  const target = jobs.find((job) => job.id === jobId);
  const refuse = (error: "unknown_job" | "job_full" | "access_denied") => ({
    result: { ok: false as const, error },
    jobs,
  });

  if (!target) return refuse("unknown_job");
  if (jobId === currentJobId) return { result: { ok: true, jobId }, jobs };
  if (target.restriction) return refuse("access_denied");
  if (target.maxPlayers !== null && target.members >= target.maxPlayers) return refuse("job_full");

  return {
    result: { ok: true, jobId },
    jobs: jobs.map((job) => {
      if (job.id === jobId) return { ...job, members: job.members + 1 };
      if (job.id === currentJobId) return { ...job, members: job.members - 1 };
      return job;
    }),
  };
}
