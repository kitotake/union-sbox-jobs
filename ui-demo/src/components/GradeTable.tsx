import type { Grade } from "../types";

export function GradeTable({ grades }: { grades: Grade[] }) {
  return (
    <table className="grades">
      <caption>Grades et salaires indicatifs</caption>
      <thead>
        <tr>
          <th scope="col">Grade</th>
          <th scope="col">Salaire</th>
        </tr>
      </thead>
      <tbody>
        {grades.map((grade, index) => (
          <tr key={grade.id}>
            <td>
              {grade.name}
              {index === 0 && <small> (grade d’entrée)</small>}
            </td>
            <td>{grade.salary} €</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}
