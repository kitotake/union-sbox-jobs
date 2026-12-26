import { useState } from "react";
import { JobDetails } from "./components/JobDetails";
import { JobList } from "./components/JobList";
import { demoJobs } from "./demoData";
import { simulateJobChange } from "./simulateJobChange";
import type { JobChangeError } from "./types";

const errorMessages: Record<JobChangeError, string> = {
  unknown_job: "Ce métier n’existe pas.",
  job_full: "Ce métier est complet. Choisissez-en un autre.",
  access_denied: "Vous n’avez pas l’autorisation requise pour ce métier.",
};

export function App() {
  const [jobs, setJobs] = useState(demoJobs);
  const [selectedId, setSelectedId] = useState(demoJobs[0].id);
  const [currentId, setCurrentId] = useState<string | null>(null);
  const [message, setMessage] = useState("");
  const selected = jobs.find((job) => job.id === selectedId)!;

  function select(jobId: string) {
    setSelectedId(jobId);
    setMessage("");
  }

  function apply() {
    const next = simulateJobChange(jobs, currentId, { jobId: selectedId });
    if (!next.result.ok) {
      setMessage(errorMessages[next.result.error]);
      return;
    }
    setJobs(next.jobs);
    setCurrentId(next.result.jobId);
    setMessage("Métier choisi (simulation).");
  }

  return (
    <main className="board">
      <header className="board__header">
        <h1>Bureau des métiers</h1>
        <p>Démonstration avec des données fictives, sans connexion au jeu.</p>
      </header>
      <JobList jobs={jobs} selectedId={selectedId} currentId={currentId} onSelect={select} />
      <JobDetails job={selected} isCurrent={selectedId === currentId} message={message} onApply={apply} />
    </main>
  );
}
