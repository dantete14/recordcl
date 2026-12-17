import { Suspense } from "react";
import type { Metadata } from "next";
import { Card } from "@/components/ui/card";
import { AuthForm } from "./auth-form";

export const metadata: Metadata = { title: "Ingresar" };

export default function LoginPage() {
  return (
    <div className="mx-auto grid max-w-md gap-4 py-6">
      <h1 className="font-display text-3xl">Bienvenido a RecordCL</h1>
      <p className="text-sm text-muted">Con tu cuenta puedes seguir peleadores, y si peleas, entrenas u organizas, activar tu perfil.</p>
      <Card>
        <Suspense fallback={<div className="h-64 animate-pulse rounded-xl bg-surface-2" />}>
          <AuthForm />
        </Suspense>
      </Card>
      <p className="text-center text-xs text-muted">Pronto: ingreso con Google y Apple.</p>
    </div>
  );
}
