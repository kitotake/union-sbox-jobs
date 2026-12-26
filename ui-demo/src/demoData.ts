import type { Job } from "./types";

export const demoJobs: Job[] = [
  {
    id: "citizen",
    name: "Citoyen",
    description: "Vit en ville et cherche sa voie.",
    maxPlayers: null,
    members: 12,
    restriction: null,
    grades: [{ id: "resident", name: "Résident", salary: 45 }],
  },
  {
    id: "medic",
    name: "Médecin",
    description: "Soigne les habitants et intervient sur les urgences.",
    maxPlayers: 3,
    members: 2,
    restriction: null,
    grades: [
      { id: "intern", name: "Interne", salary: 80 },
      { id: "doctor", name: "Docteur", salary: 110 },
    ],
  },
  {
    id: "police",
    name: "Policier",
    description: "Fait respecter la loi.",
    maxPlayers: 4,
    members: 1,
    restriction: "Accès sur autorisation",
    grades: [
      { id: "recruit", name: "Recrue", salary: 75 },
      { id: "officer", name: "Agent", salary: 95 },
      { id: "captain", name: "Capitaine", salary: 130 },
    ],
  },
  {
    id: "mechanic",
    name: "Mécanicien",
    description: "Répare les véhicules. Exemple de métier complet.",
    maxPlayers: 2,
    members: 2,
    restriction: null,
    grades: [{ id: "apprentice", name: "Apprenti", salary: 70 }],
  },
];
