"use server";
import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";
import { SELF_ASSIGNABLE_ROLES, type Role } from "@recordcl/domain";

export async function toggleRole(form: FormData) {
  const role = String(form.get("role")) as Role;
  const active = form.get("active") === "1";
  if (!SELF_ASSIGNABLE_ROLES.includes(role)) return;
  const supabase = await createClient();
  // La base de datos vuelve a validar el rol y la sesión (activate_role / deactivate_role).
  await supabase.rpc(active ? "deactivate_role" : "activate_role", { p_role: role });
  revalidatePath("/perfil");
}
