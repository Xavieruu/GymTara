export type Json = string | number | boolean | null | {
    [key: string]: Json | undefined;
} | Json[];
export type Database = {
    "public": {
        Tables: {
            "audit_log": {
                Row: {
                    "action": string;
                    "actor_id": string;
                    "created_at": string;
                    "gym_id": string;
                    "id": string;
                    "target_member_id": string;
                };
                ComputedFields: never;
                Insert: {
                    "action": string;
                    "actor_id": string;
                    "created_at"?: string;
                    "gym_id": string;
                    "id"?: string;
                    "target_member_id": string;
                };
                Update: {
                    "action"?: string;
                    "actor_id"?: string;
                    "created_at"?: string;
                    "gym_id"?: string;
                    "id"?: string;
                    "target_member_id"?: string;
                };
                Relationships: [
                    {
                        foreignKeyName: "audit_log_gym_id_fkey";
                        columns: [
                            "gym_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "gyms";
                        referencedColumns: [
                            "id"
                        ];
                    },
                    {
                        foreignKeyName: "audit_log_target_member_id_gym_id_fkey";
                        columns: [
                            "target_member_id",
                            "gym_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "memberships";
                        referencedColumns: [
                            "member_id",
                            "gym_id"
                        ];
                    }
                ];
            };
            "check_ins": {
                Row: {
                    "checked_in_at": string;
                    "counts_as_visit": boolean;
                    "gym_id": string;
                    "id": string;
                    "member_id": string;
                    "source": string;
                    "tag_id": string | null;
                };
                ComputedFields: never;
                Insert: {
                    "checked_in_at"?: string;
                    "counts_as_visit": boolean;
                    "gym_id": string;
                    "id"?: string;
                    "member_id": string;
                    "source": string;
                    "tag_id"?: string | null;
                };
                Update: {
                    "checked_in_at"?: string;
                    "counts_as_visit"?: boolean;
                    "gym_id"?: string;
                    "id"?: string;
                    "member_id"?: string;
                    "source"?: string;
                    "tag_id"?: string | null;
                };
                Relationships: [
                    {
                        foreignKeyName: "check_ins_gym_id_fkey";
                        columns: [
                            "gym_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "gyms";
                        referencedColumns: [
                            "id"
                        ];
                    },
                    {
                        foreignKeyName: "check_ins_gym_id_tag_id_fkey";
                        columns: [
                            "gym_id",
                            "tag_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "nfc_tags";
                        referencedColumns: [
                            "gym_id",
                            "id"
                        ];
                    },
                    {
                        foreignKeyName: "check_ins_member_id_fkey";
                        columns: [
                            "member_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "profiles";
                        referencedColumns: [
                            "id"
                        ];
                    },
                    {
                        foreignKeyName: "check_ins_member_id_gym_id_fkey";
                        columns: [
                            "member_id",
                            "gym_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "memberships";
                        referencedColumns: [
                            "member_id",
                            "gym_id"
                        ];
                    }
                ];
            };
            "gym_staff": {
                Row: {
                    "created_at": string;
                    "gym_id": string;
                    "role": string;
                    "user_id": string;
                };
                ComputedFields: never;
                Insert: {
                    "created_at"?: string;
                    "gym_id": string;
                    "role": string;
                    "user_id": string;
                };
                Update: {
                    "created_at"?: string;
                    "gym_id"?: string;
                    "role"?: string;
                    "user_id"?: string;
                };
                Relationships: [
                    {
                        foreignKeyName: "gym_staff_gym_id_fkey";
                        columns: [
                            "gym_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "gyms";
                        referencedColumns: [
                            "id"
                        ];
                    }
                ];
            };
            "gyms": {
                Row: {
                    "address": string | null;
                    "created_at": string;
                    "id": string;
                    "name": string;
                };
                ComputedFields: never;
                Insert: {
                    "address"?: string | null;
                    "created_at"?: string;
                    "id"?: string;
                    "name": string;
                };
                Update: {
                    "address"?: string | null;
                    "created_at"?: string;
                    "id"?: string;
                    "name"?: string;
                };
                Relationships: [
                ];
            };
            "membership_plans": {
                Row: {
                    "gym_id": string;
                    "id": string;
                    "is_active": boolean;
                    "name": string;
                    "price_centavos": number;
                    "type": string;
                    "visits_included": number | null;
                };
                ComputedFields: never;
                Insert: {
                    "gym_id": string;
                    "id"?: string;
                    "is_active"?: boolean;
                    "name": string;
                    "price_centavos": number;
                    "type": string;
                    "visits_included"?: number | null;
                };
                Update: {
                    "gym_id"?: string;
                    "id"?: string;
                    "is_active"?: boolean;
                    "name"?: string;
                    "price_centavos"?: number;
                    "type"?: string;
                    "visits_included"?: number | null;
                };
                Relationships: [
                    {
                        foreignKeyName: "membership_plans_gym_id_fkey";
                        columns: [
                            "gym_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "gyms";
                        referencedColumns: [
                            "id"
                        ];
                    }
                ];
            };
            "memberships": {
                Row: {
                    "archived_from": string | null;
                    "cash_revision": number;
                    "gym_id": string;
                    "id": string;
                    "member_id": string;
                    "plan_id": string | null;
                    "status": string;
                    "valid_until": string | null;
                    "visits_remaining": number | null;
                };
                ComputedFields: never;
                Insert: {
                    "archived_from"?: string | null;
                    "cash_revision"?: number;
                    "gym_id": string;
                    "id"?: string;
                    "member_id": string;
                    "plan_id"?: string | null;
                    "status"?: string;
                    "valid_until"?: string | null;
                    "visits_remaining"?: number | null;
                };
                Update: {
                    "archived_from"?: string | null;
                    "cash_revision"?: number;
                    "gym_id"?: string;
                    "id"?: string;
                    "member_id"?: string;
                    "plan_id"?: string | null;
                    "status"?: string;
                    "valid_until"?: string | null;
                    "visits_remaining"?: number | null;
                };
                Relationships: [
                    {
                        foreignKeyName: "memberships_gym_id_fkey";
                        columns: [
                            "gym_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "gyms";
                        referencedColumns: [
                            "id"
                        ];
                    },
                    {
                        foreignKeyName: "memberships_gym_id_plan_id_fkey";
                        columns: [
                            "gym_id",
                            "plan_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "membership_plans";
                        referencedColumns: [
                            "gym_id",
                            "id"
                        ];
                    },
                    {
                        foreignKeyName: "memberships_member_id_fkey";
                        columns: [
                            "member_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "profiles";
                        referencedColumns: [
                            "id"
                        ];
                    }
                ];
            };
            "nfc_tags": {
                Row: {
                    "created_at": string;
                    "gym_id": string;
                    "id": string;
                    "is_active": boolean;
                    "label": string;
                    "token_hash": string;
                };
                ComputedFields: never;
                Insert: {
                    "created_at"?: string;
                    "gym_id": string;
                    "id"?: string;
                    "is_active"?: boolean;
                    "label": string;
                    "token_hash": string;
                };
                Update: {
                    "created_at"?: string;
                    "gym_id"?: string;
                    "id"?: string;
                    "is_active"?: boolean;
                    "label"?: string;
                    "token_hash"?: string;
                };
                Relationships: [
                    {
                        foreignKeyName: "nfc_tags_gym_id_fkey";
                        columns: [
                            "gym_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "gyms";
                        referencedColumns: [
                            "id"
                        ];
                    }
                ];
            };
            "payments": {
                Row: {
                    "amount_centavos": number;
                    "checkout_plan_id": string | null;
                    "checkout_started_at": string | null;
                    "checkout_url": string | null;
                    "checkout_visits": number | null;
                    "id": string;
                    "membership_id": string;
                    "paid_at": string | null;
                    "provider": string;
                    "provider_ref": string | null;
                    "recorded_by": string | null;
                    "status": string;
                };
                ComputedFields: never;
                Insert: {
                    "amount_centavos": number;
                    "checkout_plan_id"?: string | null;
                    "checkout_started_at"?: string | null;
                    "checkout_url"?: string | null;
                    "checkout_visits"?: number | null;
                    "id"?: string;
                    "membership_id": string;
                    "paid_at"?: string | null;
                    "provider": string;
                    "provider_ref"?: string | null;
                    "recorded_by"?: string | null;
                    "status"?: string;
                };
                Update: {
                    "amount_centavos"?: number;
                    "checkout_plan_id"?: string | null;
                    "checkout_started_at"?: string | null;
                    "checkout_url"?: string | null;
                    "checkout_visits"?: number | null;
                    "id"?: string;
                    "membership_id"?: string;
                    "paid_at"?: string | null;
                    "provider"?: string;
                    "provider_ref"?: string | null;
                    "recorded_by"?: string | null;
                    "status"?: string;
                };
                Relationships: [
                    {
                        foreignKeyName: "payments_checkout_plan_id_fkey";
                        columns: [
                            "checkout_plan_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "membership_plans";
                        referencedColumns: [
                            "id"
                        ];
                    },
                    {
                        foreignKeyName: "payments_membership_id_fkey";
                        columns: [
                            "membership_id"
                        ];
                        isOneToOne: false;
                        referencedRelation: "memberships";
                        referencedColumns: [
                            "id"
                        ];
                    }
                ];
            };
            "profiles": {
                Row: {
                    "age_confirmed_at": string | null;
                    "consent_at": string | null;
                    "consent_version": string | null;
                    "created_at": string;
                    "full_name": string | null;
                    "id": string;
                    "phone": string | null;
                    "phone_verified": boolean;
                    "username": string | null;
                };
                ComputedFields: never;
                Insert: {
                    "age_confirmed_at"?: string | null;
                    "consent_at"?: string | null;
                    "consent_version"?: string | null;
                    "created_at"?: string;
                    "full_name"?: string | null;
                    "id": string;
                    "phone"?: string | null;
                    "phone_verified"?: boolean;
                    "username"?: string | null;
                };
                Update: {
                    "age_confirmed_at"?: string | null;
                    "consent_at"?: string | null;
                    "consent_version"?: string | null;
                    "created_at"?: string;
                    "full_name"?: string | null;
                    "id"?: string;
                    "phone"?: string | null;
                    "phone_verified"?: boolean;
                    "username"?: string | null;
                };
                Relationships: [
                ];
            };
        };
        Views: {
            [_ in never]: never;
        };
        Functions: {
            "accept_onboarding": {
                Args: {
                    "accepted": boolean;
                    "confirmed_18": boolean;
                    "notice_version": string;
                };
                Returns: undefined;
            };
            "accept_staff_invitation": {
                Args: {
                    "invitation": string;
                };
                Returns: undefined;
            };
            "account_deletion": {
                Args: {
                    "confirmation": string;
                    "expected_id": string;
                };
                Returns: string;
            };
            "attendance_report": {
                Args: {
                    "anchor": string;
                    "page_number"?: number;
                    "period": string;
                };
                Returns: Json;
            };
            "deactivate_nfc_tag": {
                Args: {
                    "target": string;
                };
                Returns: undefined;
            };
            "deletion_requests": {
                Args: Record<PropertyKey, never>;
                Returns: {
                    "account": string;
                    "request_id": string;
                    "requested_at": string;
                }[];
            };
            "export_my_data": {
                Args: Record<PropertyKey, never>;
                Returns: Json;
            };
            "get_member_detail": {
                Args: {
                    "target": string;
                };
                Returns: Json;
            };
            "invite_staff": {
                Args: {
                    "address": string;
                };
                Returns: undefined;
            };
            "manage_member": {
                Args: {
                    "action_name": string;
                    "display_name"?: string;
                    "handle"?: string;
                    "target"?: string;
                };
                Returns: string;
            };
            "manual_check_in": {
                Args: {
                    "target": string;
                };
                Returns: Json;
            };
            "member_attendance": {
                Args: {
                    "page_number"?: number;
                    "target": string;
                };
                Returns: Json;
            };
            "member_dashboard": {
                Args: Record<PropertyKey, never>;
                Returns: Json;
            };
            "member_home": {
                Args: Record<PropertyKey, never>;
                Returns: Json;
            };
            "my_staff_invitation": {
                Args: Record<PropertyKey, never>;
                Returns: string;
            };
            "perform_check_in": {
                Args: {
                    "club": string;
                    "digest": string;
                    "method": string;
                    "person": string;
                    "tag": string;
                };
                Returns: Json;
            };
            "recent_attendance": {
                Args: Record<PropertyKey, never>;
                Returns: {
                    "checked_in_at": string;
                    "counts_as_visit": boolean;
                    "display_name": string;
                    "id": string;
                    "source": string;
                }[];
            };
            "record_cash": {
                Args: {
                    "confirmation": string;
                    "target": string;
                };
                Returns: string;
            };
            "register_nfc_tag": {
                Args: {
                    "tag_label": string;
                };
                Returns: string;
            };
            "remove_staff_access": {
                Args: {
                    "entry": string;
                    "granted_at"?: string;
                };
                Returns: undefined;
            };
            "reserve_checkout": {
                Args: {
                    "buyer": string;
                    "requested_plan": string;
                };
                Returns: Json;
            };
            "review_deletion": {
                Args: {
                    "approve": boolean;
                    "target": string;
                };
                Returns: undefined;
            };
            "rotating_qr": {
                Args: {
                    "target": string;
                };
                Returns: string;
            };
            "sandbox_revenue": {
                Args: {
                    "report_year": number;
                };
                Returns: {
                    "centavos": number;
                    "month_number": number;
                    "provider": string;
                    "receipts": number;
                }[];
            };
            "save_member_profile": {
                Args: {
                    "accepted"?: boolean;
                    "confirmed_18"?: boolean;
                    "notice_version"?: string;
                    "requested_username": string;
                };
                Returns: undefined;
            };
            "select_membership_plan": {
                Args: {
                    "expected_price": number;
                    "expected_visits": number;
                    "requested_plan": string;
                };
                Returns: undefined;
            };
            "set_checkout_result": {
                Args: {
                    "hosted_url": string;
                    "payment": string;
                    "session_ref": string;
                };
                Returns: undefined;
            };
            "staff_members": {
                Args: Record<PropertyKey, never>;
                Returns: {
                    "full_name": string;
                    "last_visit": string;
                    "membership_id": string;
                    "status": string;
                    "username": string;
                }[];
            };
            "staff_roster": {
                Args: Record<PropertyKey, never>;
                Returns: {
                    "added_at": string;
                    "email": string;
                    "entry_id": string;
                    "expires_at": string;
                    "kind": string;
                }[];
            };
            "start_membership": {
                Args: Record<PropertyKey, never>;
                Returns: undefined;
            };
        };
        Enums: {
            [_ in never]: never;
        };
        CompositeTypes: {
            [_ in never]: never;
        };
    };
};
type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">;
type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">];
export type Tables<DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"]) | {
    schema: keyof DatabaseWithoutInternals;
}, TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
} ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] & DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"]) : never = never> = DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
} ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] & DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
    Row: infer R;
} ? R : never : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"]) ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
    Row: infer R;
} ? R : never : never;
export type TablesInsert<DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"] | {
    schema: keyof DatabaseWithoutInternals;
}, TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
} ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] : never = never> = DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
} ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
    Insert: infer I;
} ? I : never : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"] ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
    Insert: infer I;
} ? I : never : never;
export type TablesUpdate<DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"] | {
    schema: keyof DatabaseWithoutInternals;
}, TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
} ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] : never = never> = DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
} ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
    Update: infer U;
} ? U : never : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"] ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
    Update: infer U;
} ? U : never : never;
export type Enums<DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"] | {
    schema: keyof DatabaseWithoutInternals;
}, EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
} ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"] : never = never> = DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
} ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName] : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"] ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions] : never;
export type CompositeTypes<PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"] | {
    schema: keyof DatabaseWithoutInternals;
}, CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
} ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"] : never = never> = PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
} ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName] : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"] ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions] : never;
export const Constants = {
    "public": {
        Enums: {}
    }
} as const;
