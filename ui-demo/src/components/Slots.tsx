import type { Job } from "../types";

export function Slots({ job }: { job: Job }) {
  if (job.maxPlayers === null) return <span className="slots">Places illimitées</span>;

  const free = job.maxPlayers - job.members;
  return (
    <span className="slots">
      <span className="slots__pips" aria-hidden="true">
        {Array.from({ length: job.maxPlayers }, (_, i) => (
          <span key={i} className={i < job.members ? "slots__pip slots__pip--taken" : "slots__pip"} />
        ))}
      </span>
      {free === 0 ? "Complet" : `${free} ${free > 1 ? "places libres" : "place libre"}`}
    </span>
  );
}
