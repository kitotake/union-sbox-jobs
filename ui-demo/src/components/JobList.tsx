import type { Job } from "../types";
import { Slots } from "./Slots";

interface Props {
  jobs: Job[];
  selectedId: string;
  currentId: string | null;
  onSelect: (jobId: string) => void;
}

export function JobList({ jobs, selectedId, currentId, onSelect }: Props) {
  return (
    <ul className="job-list">
      {jobs.map((job) => (
        <li key={job.id}>
          <button
            type="button"
            className="job-list__item"
            aria-pressed={job.id === selectedId}
            onClick={() => onSelect(job.id)}
          >
            <span className="job-list__name">
              {job.name}
              {job.id === currentId && <span className="job-list__current">Votre métier</span>}
            </span>
            <span className="job-list__description">{job.description}</span>
            <Slots job={job} />
          </button>
        </li>
      ))}
    </ul>
  );
}
