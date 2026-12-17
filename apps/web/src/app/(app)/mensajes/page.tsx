import type { Metadata } from "next";
import { EmptyState } from "@/components/ui/empty-state";
export const metadata: Metadata = { title: "Mensajes" };
export default function Page() {
  return (
    <EmptyState icon="💬" title="Aún no tienes mensajes">
      Podrás hablar con tu gimnasio, tus entrenadores y los organizadores de tus eventos. Llega en la Fase 4.
    </EmptyState>
  );
}
