import { NextResponse } from 'next/server';
import { supabase } from '@/lib/supabaseClient';

// Define the expected shape of the lead data coming from the form
interface LeadData {
    client_id: string; // We'll need a way to identify which client this lead belongs to
    nombre?: string;
    apellidos?: string;
    email?: string;
    telefono?: string;
    ciudad?: string;
    interes?: string;
    gclid?: string;
    gbraid?: string;
    bfclid?: string;
    fbc?: string;
    fbp?: string;
    ga_cookie?: string;
    gcl_aw?: string;
    fuente?: string;
    landing_url?: string;
    precio_con_iva?: number;
    id_transaccion?: string;
    moneda_conversion?: string;
}

/**
 * Handles POST requests to ingest a new lead.
 * @param request - The incoming Next.js request object.
 */
export async function POST(request: Request) {
  try {
    const body: LeadData = await request.json();

    // --- Basic Validation ---
    // A lead must be associated with a client.
    // In a real-world scenario, you might also have an API key per client.
    if (!body.client_id) {
      return NextResponse.json({ error: '`client_id` is required.' }, { status: 400 });
    }

    // You could add more validation here (e.g., check for valid email format)

    // --- Insert into Supabase ---
    // The 'status' field will default to 'Lead' as defined in the database schema.
    const { data, error } = await supabase
      .from('leads')
      .insert([
        {
          client_id: body.client_id,
          nombre: body.nombre,
          apellidos: body.apellidos,
          email: body.email,
          telefono: body.telefono,
          ciudad: body.ciudad,
          interes: body.interes,
          gclid: body.gclid,
          gbraid: body.gbraid,
          bfclid: body.bfclid,
          fbc: body.fbc,
          fbp: body.fbp,
          ga_cookie: body.ga_cookie,
          gcl_aw: body.gcl_aw,
          fuente: body.fuente,
          landing_url: body.landing_url,
          precio_con_iva: body.precio_con_iva,
          id_transaccion: body.id_transaccion,
          moneda_conversion: body.moneda_conversion,
        },
      ])
      .select()
      .single();

    // Handle potential database errors
    if (error) {
      console.error('Supabase error:', error);
      return NextResponse.json({ error: 'Failed to create lead.', details: error.message }, { status: 500 });
    }

    // --- Success Response ---
    return NextResponse.json({ message: 'Lead created successfully.', lead: data }, { status: 201 });

  } catch (err) {
    // Handle unexpected errors (e.g., invalid JSON in request body)
    console.error('API error:', err);
    return NextResponse.json({ error: 'An unexpected error occurred.' }, { status: 500 });
  }
}
