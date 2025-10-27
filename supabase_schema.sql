-- ========= BORRADO SEGURO DE OBJETOS EXISTENTES (PARA RE-EJECUCIÓN) =========
-- ¡Atención! Esto eliminará los datos si las tablas ya existen.
DROP TABLE IF EXISTS "public"."lead_comments" CASCADE;
DROP TABLE IF EXISTS "public"."leads" CASCADE;
DROP TABLE IF EXISTS "public"."profiles" CASCADE;
DROP TABLE IF EXISTS "public"."clients" CASCADE;
DROP TYPE IF EXISTS "public"."lead_status" CASCADE;


-- ========= HABILITAR EXTENSIONES NECESARIAS =========
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";


-- ========= DEFINICIÓN DE TIPOS (ENUMS) =========
CREATE TYPE public.lead_status AS ENUM ('Lead', 'Lead cualificado', 'Cliente/Compra');


-- ========= TABLA DE CLIENTES (EMPRESAS) =========
CREATE TABLE public.clients (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ,
    google_ads_customer_id TEXT,
    google_ads_developer_token TEXT,
    google_ads_oauth_client_id TEXT,
    google_ads_oauth_client_secret TEXT,
    google_ads_oauth_refresh_token TEXT,
    google_conversion_mapping JSONB,
    gtm_server_url TEXT,
    gtm_preview_header TEXT,
    gtm_preview_enabled BOOLEAN DEFAULT FALSE,
    gtm_additional_fields JSONB,
    meta_capi_pixel_id TEXT,
    meta_capi_access_token TEXT,
    meta_capi_action_source TEXT,
    meta_capi_purchase_event_name TEXT,
    meta_capi_lead_event_name TEXT
);
COMMENT ON TABLE public.clients IS 'Almacena la información de cada empresa cliente y sus configuraciones de API.';


-- ========= TABLA DE PERFILES DE USUARIO =========
CREATE TABLE public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    client_id UUID NOT NULL REFERENCES public.clients(id) ON DELETE CASCADE,
    full_name TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.profiles IS 'Tabla de perfiles que extiende auth.users para vincular usuarios a clientes.';


-- ========= TABLA DE LEADS =========
CREATE TABLE public.leads (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    client_id UUID NOT NULL REFERENCES public.clients(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    status public.lead_status NOT NULL DEFAULT 'Lead',
    nombre TEXT,
    apellidos TEXT,
    email TEXT,
    telefono TEXT,
    ciudad TEXT,
    interes TEXT,
    gclid TEXT,
    gbraid TEXT,
    bfclid TEXT,
    fbc TEXT,
    fbp TEXT,
    ga_cookie TEXT,
    gcl_aw TEXT,
    fuente TEXT,
    landing_url TEXT,
    precio_con_iva NUMERIC(10, 2),
    id_transaccion TEXT,
    moneda_conversion VARCHAR(3)
);
COMMENT ON TABLE public.leads IS 'Contiene todos los leads capturados de los formularios.';


-- ========= TABLA DE COMENTARIOS DE LEADS =========
CREATE TABLE public.lead_comments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    lead_id UUID NOT NULL REFERENCES public.leads(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    comment TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
COMMENT ON TABLE public.lead_comments IS 'Almacena los comentarios realizados por los usuarios sobre los leads.';


-- ========= POLÍTICAS DE SEGURIDAD (ROW LEVEL SECURITY) =========
-- 1. Activar RLS para todas las tablas
ALTER TABLE public.clients ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.leads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lead_comments ENABLE ROW LEVEL SECURITY;

-- 2. Políticas para `profiles`
DROP POLICY IF EXISTS "Users can view their own profile" ON public.profiles;
CREATE POLICY "Users can view their own profile" ON public.profiles FOR SELECT USING (auth.uid() = id);
DROP POLICY IF EXISTS "Users can update their own profile" ON public.profiles;
CREATE POLICY "Users can update their own profile" ON public.profiles FOR UPDATE USING (auth.uid() = id);

-- 3. Políticas para `clients`
DROP POLICY IF EXISTS "Users can view data of their own client" ON public.clients;
CREATE POLICY "Users can view data of their own client" ON public.clients FOR SELECT USING (id = (SELECT client_id FROM public.profiles WHERE id = auth.uid()));

-- 4. Políticas para `leads`
DROP POLICY IF EXISTS "Users can view leads from their own client" ON public.leads;
CREATE POLICY "Users can view leads from their own client" ON public.leads FOR SELECT USING (client_id = (SELECT client_id FROM public.profiles WHERE id = auth.uid()));
DROP POLICY IF EXISTS "Users can update leads from their own client" ON public.leads;
CREATE POLICY "Users can update leads from their own client" ON public.leads FOR UPDATE USING (client_id = (SELECT client_id FROM public.profiles WHERE id = auth.uid()));

-- 5. Políticas para `lead_comments`
DROP POLICY IF EXISTS "Users can manage comments for their client leads" ON public.lead_comments;
CREATE POLICY "Users can manage comments for their client leads" ON public.lead_comments FOR ALL USING ((user_id = auth.uid()) AND (lead_id IN (SELECT id FROM public.leads WHERE client_id = (SELECT client_id FROM public.profiles WHERE id = auth.uid()))));
