import type { Job } from "../types";
import { GradeTable } from "./GradeTable";
import { Slots } from "./Slots";

interface Props {
  job: Job;
  isCurrent: boolean;
  message: string;
  onApply: () => void;
}

export function JobDetails({ job, isCurrent, message, onApply }: Props) {
  return (
    <section className="details">
      <h2>{job.name}</h2>
      <p>{job.description}</p>
      <Slots job={job} />
      {job.restriction && <p className="details__restriction">{job.restriction}</p>}
      <GradeTable grades={job.grades} />
      <button type="button" className="details__apply" disabled={isCurrent} onClick={onApply}>
        {isCurrent ? "Métier actuel" : "Choisir ce métier"}
      </button>
      <p role="status">{message}</p>
    </section>
  );
}
