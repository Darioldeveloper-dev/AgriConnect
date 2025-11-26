# 🛠️ AgriConnect Utility Scripts

**Purpose:** Helper scripts for database queries and troubleshooting  
**Location:** `C:\Dev\AgriConnect\scripts\`

---

## 📁 Available Scripts

### 1. **query-db.ps1** - Database Query Tool

**Purpose:** Query Supabase database tables directly from PowerShell

**Usage:**
```powershell
cd C:\Dev\AgriConnect\scripts
.\query-db.ps1 -Table "profiles" -Select "id,full_name,email,role" -Limit 10
```

**Parameters:**
- `-Table` (required): Table name (e.g., profiles, crops, messages)
- `-Select` (optional): Columns to select (default: "*")
- `-Limit` (optional): Number of rows (default: 100)
- `-Filter` (optional): Additional filters (e.g., "role=eq.admin")

**Examples:**
```powershell
# Get all admin users
.\query-db.ps1 -Table "profiles" -Filter "role=eq.admin"

# Get recent crops
.\query-db.ps1 -Table "crops" -Select "id,crop_name,price,farmer_id" -Limit 20

# Check notifications
.\query-db.ps1 -Table "notifications" -Filter "is_read=eq.false"
```

---

## 🗑️ Removed Scripts (Obsolete)

The following scripts have been **removed** as they were one-time fixes:

- ❌ `apply-fix.ps1` - Applied profile RLS fix
- ❌ `apply-notification-migration.ps1` - Applied notifications table
- ❌ `apply-settings-migration.ps1` - Applied settings table
- ❌ `check-policies.ps1` - Policy verification (no longer needed)
- ❌ `check-user-role.ps1` - User role checker (diagnostic only)
- ❌ `confirm-users.ps1` - User confirmation (diagnostic only)
- ❌ `create-settings-table.ps1` - Settings table creation (applied)
- ❌ `fix-registration.ps1` - Registration fix (applied)
- ❌ `FIX_REGISTRATION_POLICY.sql` - SQL fix (applied)
- ❌ `fix-profile-policy.ps1` - RLS policy fix (applied via migrations 0004-0007)

**Reason:** All database changes are now managed through Supabase migrations:
- Use `supabase db push` to apply new migrations
- All migrations tracked in `supabase/migrations/` folder
- No need for manual fix scripts

---

## 💡 Best Practices

### Database Changes
**Always use migrations** instead of manual scripts:

```powershell
# Create new migration
cd C:\Dev\AgriConnect
supabase migration new your_migration_name

# Edit the generated file in supabase/migrations/

# Apply to database
supabase db push
```

### Query Database
Use `query-db.ps1` for quick checks:

```powershell
cd C:\Dev\AgriConnect\scripts

# Check admin users
.\query-db.ps1 -Table "profiles" -Filter "role=eq.admin"

# Check listings
.\query-db.ps1 -Table "crops" -Select "id,crop_name,status" -Limit 50

# Check reports
.\query-db.ps1 -Table "reports" -Filter "status=eq.pending"
```

### Troubleshooting
If you need to debug database issues:

1. Use `query-db.ps1` to check data
2. Use Supabase Dashboard SQL Editor for complex queries
3. Check RLS policies in Supabase Dashboard > Authentication > Policies
4. Review migration history: `supabase db push --dry-run`

---

## 📚 Related Documentation

- **Database Migrations:** `supabase/migrations/`
- **API Endpoints:** `supabase/docs/endpoints.md`
- **Authentication:** `supabase/docs/auth.md`
- **Project Config:** `PROJECT_CONFIG.md`

---

**Last Updated:** November 24, 2025  
**Status:** ✅ Clean and consolidated
