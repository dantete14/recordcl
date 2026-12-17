import type { Metadata } from "next";
import { EmptyState } from "@/components/ui/empty-state";
import { ButtonLink } from "@/components/ui/button";
export const metadata: Metadata = { title: "Buscar" };
export default function Page() {
  return (
    <EmptyState icon="🔎" title="Buscador de peleadores" action={<ButtonLink href="/" variant="secondary">Ver destacados</ButtonLink>}>
      Aquí podrás buscar por nombre, apodo, gimnasio o evento, y filtrar por disciplina, peso, región y récord. Llega en la Fase 2.
    </EmptyState>
  );
}
