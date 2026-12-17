import type { Metadata } from "next";
import { EmptyState } from "@/components/ui/empty-state";
export const metadata: Metadata = { title: "Notificaciones" };
export default function Page() {
  return (
    <EmptyState icon="🔔" title="Todo al día">
      Aquí te avisaremos de invitaciones, resultados, cambios de récord y vencimientos de tu apto médico. Llega en la Fase 4.
    </EmptyState>
  );
}
