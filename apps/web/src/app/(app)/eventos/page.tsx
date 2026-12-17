import type { Metadata } from "next";
import { EmptyState } from "@/components/ui/empty-state";
import { ButtonLink } from "@/components/ui/button";
export const metadata: Metadata = { title: "Eventos" };
export default function Page() {
  return (
    <EmptyState icon="📅" title="Cartelera de eventos" action={<ButtonLink href="/" variant="secondary">Ver próximos eventos</ButtonLink>}>
      Aquí verás todos los eventos con su cartelera, el cara a cara de cada pelea y los resultados en vivo. Llega en la Fase 3.
    </EmptyState>
  );
}
