"use client";

import React, { useState } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import { z } from "zod";
import {
  AlertTriangle,
  Briefcase,
  Building2,
  Edit3,
  Eye,
  Plus,
  Power,
  RefreshCw,
  Search,
  Trash2,
} from "lucide-react";
import { toast } from "sonner";
import { apiRequest, ApiError } from "@/lib/api-client";
import { useAuth } from "@/lib/auth-context";
import { formatDate } from "@/lib/utils";
import type { Department, DepartmentDetail } from "@/types/api";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent } from "@/components/ui/card";
import { Dialog } from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Skeleton } from "@/components/ui/skeleton";

const departmentSchema = z.object({
  code: z
    .string()
    .trim()
    .min(2, "Code must be at least 2 characters")
    .max(20, "Code cannot exceed 20 characters")
    .regex(/^[A-Za-z0-9_-]+$/, "Use letters, numbers, hyphens, or underscores only"),
  name: z
    .string()
    .trim()
    .min(2, "Department name is required")
    .max(100, "Name cannot exceed 100 characters"),
  description: z.string().max(500, "Max 500 characters").optional().or(z.literal("")),
  is_active: z.boolean(),
});

type DepartmentFormValues = z.infer<typeof departmentSchema>;

export default function DepartmentsPage() {
  const { isAdmin } = useAuth();
  const queryClient = useQueryClient();

  const [search, setSearch] = useState("");
  const [statusFilter, setStatusFilter] = useState<"all" | "active" | "inactive">("all");
  const [density, setDensity] = useState<"comfortable" | "compact">("comfortable");

  const [formOpen, setFormOpen] = useState(false);
  const [editingDept, setEditingDept] = useState<Department | null>(null);
  const [detailDeptId, setDetailDeptId] = useState<string | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<Department | null>(null);

  const queryParams = new URLSearchParams();
  if (search.trim()) queryParams.set("search", search.trim());
  if (statusFilter === "active") queryParams.set("active_only", "true");
  if (statusFilter === "inactive") queryParams.set("active_only", "false");

  const {
    data: departments = [],
    isLoading,
    isError,
    error,
    refetch,
  } = useQuery({
    queryKey: ["departments", search, statusFilter],
    queryFn: () =>
      apiRequest<Department[]>(
        `/departments${queryParams.toString() ? `?${queryParams.toString()}` : ""}`
      ),
  });

  const { data: deptDetail, isLoading: detailLoading } = useQuery({
    queryKey: ["department-detail", detailDeptId],
    queryFn: () => apiRequest<DepartmentDetail>(`/departments/${detailDeptId}`),
    enabled: Boolean(detailDeptId),
  });

  const form = useForm<DepartmentFormValues>({
    resolver: zodResolver(departmentSchema),
    defaultValues: {
      code: "",
      name: "",
      description: "",
      is_active: true,
    },
  });

  const saveMutation = useMutation({
    mutationFn: async (values: DepartmentFormValues) => {
      const payload = {
        code: values.code.toUpperCase(),
        name: values.name,
        description: values.description || null,
        is_active: values.is_active,
      };
      if (editingDept) {
        return apiRequest<Department>(`/departments/${editingDept.id}`, {
          method: "PATCH",
          body: JSON.stringify(payload),
        });
      }
      return apiRequest<Department>("/departments", {
        method: "POST",
        body: JSON.stringify(payload),
      });
    },
    onSuccess: () => {
      toast.success(
        editingDept ? "Department updated successfully." : "Department created successfully."
      );
      setFormOpen(false);
      setEditingDept(null);
      queryClient.invalidateQueries({ queryKey: ["departments"] });
    },
    onError: (err) => {
      toast.error(err instanceof ApiError ? err.detail : "Failed to save department.");
    },
  });

  const toggleActiveMutation = useMutation({
    mutationFn: (dept: Department) =>
      apiRequest<Department>(`/departments/${dept.id}`, {
        method: "PATCH",
        body: JSON.stringify({ is_active: !dept.is_active }),
      }),
    onSuccess: (updated) => {
      toast.success(
        `${updated.name} is now ${updated.is_active ? "Active" : "Inactive"}.`
      );
      queryClient.invalidateQueries({ queryKey: ["departments"] });
    },
    onError: (err) => {
      toast.error(err instanceof ApiError ? err.detail : "Failed to update status.");
    },
  });

  const deleteMutation = useMutation({
    mutationFn: (deptId: string) =>
      apiRequest(`/departments/${deptId}`, { method: "DELETE" }),
    onSuccess: () => {
      toast.success("Department deleted.");
      setDeleteTarget(null);
      queryClient.invalidateQueries({ queryKey: ["departments"] });
    },
    onError: (err) => {
      toast.error(err instanceof ApiError ? err.detail : "Unable to delete department.");
    },
  });

  const openCreateModal = () => {
    setEditingDept(null);
    form.reset({ code: "", name: "", description: "", is_active: true });
    setFormOpen(true);
  };

  const openEditModal = (dept: Department) => {
    setEditingDept(dept);
    form.reset({
      code: dept.code,
      name: dept.name,
      description: dept.description || "",
      is_active: dept.is_active,
    });
    setFormOpen(true);
  };

  const cellPad = density === "compact" ? "px-3 py-2" : "px-4 py-3";

  return (
    <div className="space-y-5">
      {/* Header */}
      <div className="flex flex-col justify-between gap-3 sm:flex-row sm:items-center">
        <div>
          <h1 className="text-xl font-semibold tracking-tight text-foreground">
            Department Management
          </h1>
          <p className="text-xs text-muted-foreground">
            Dynamically manage Jolly Clamps Private Limited hiring departments and view linked openings.
          </p>
        </div>
        {isAdmin && (
          <Button onClick={openCreateModal}>
            <Plus className="h-4 w-4" />
            Add Department
          </Button>
        )}
      </div>

      {/* Filters & Density Toolbar */}
      <Card>
        <CardContent className="flex flex-col gap-3 p-4 sm:flex-row sm:items-center sm:justify-between">
          <div className="flex flex-1 flex-wrap items-center gap-2">
            <div className="relative w-full sm:max-w-xs">
              <Search className="pointer-events-none absolute left-2.5 top-2.5 h-4 w-4 text-muted-foreground" />
              <Input
                placeholder="Search by code, name, or description..."
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                className="pl-8"
              />
            </div>

            <select
              aria-label="Filter by department status"
              value={statusFilter}
              onChange={(e) =>
                setStatusFilter(e.target.value as "all" | "active" | "inactive")
              }
              className="h-9 rounded-md border border-input bg-background px-3 text-xs text-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
            >
              <option value="all">All Statuses</option>
              <option value="active">Active Only</option>
              <option value="inactive">Inactive Only</option>
            </select>
          </div>

          <div className="flex items-center gap-2">
            <span className="text-xs text-muted-foreground">Density:</span>
            <Button
              variant={density === "comfortable" ? "secondary" : "ghost"}
              size="sm"
              onClick={() => setDensity("comfortable")}
            >
              Comfortable
            </Button>
            <Button
              variant={density === "compact" ? "secondary" : "ghost"}
              size="sm"
              onClick={() => setDensity("compact")}
            >
              Compact
            </Button>
          </div>
        </CardContent>
      </Card>

      {/* Department Table */}
      <Card>
        <CardContent className="p-0">
          {isLoading ? (
            <div className="space-y-3 p-5">
              {Array.from({ length: 5 }).map((_, i) => (
                <Skeleton key={i} className="h-10 w-full" />
              ))}
            </div>
          ) : isError ? (
            <div className="flex flex-col items-center justify-center py-12 text-center">
              <AlertTriangle className="h-8 w-8 text-destructive" />
              <p className="mt-2 text-sm font-medium">Failed to load departments</p>
              <p className="mt-1 text-xs text-muted-foreground">
                {error instanceof Error ? error.message : "Unknown error"}
              </p>
              <Button variant="outline" size="sm" className="mt-4" onClick={() => refetch()}>
                <RefreshCw className="h-3.5 w-3.5" />
                Retry
              </Button>
            </div>
          ) : departments.length === 0 ? (
            <div className="flex flex-col items-center justify-center py-14 text-center">
              <Building2 className="h-9 w-9 text-muted-foreground" />
              <p className="mt-3 text-sm font-medium text-foreground">
                No departments found
              </p>
              <p className="mt-1 text-xs text-muted-foreground">
                {search || statusFilter !== "all"
                  ? "Adjust your search or status filter to see departments."
                  : "Create your first hiring department to organize job openings."}
              </p>
              {isAdmin && !search && statusFilter === "all" && (
                <Button size="sm" className="mt-4" onClick={openCreateModal}>
                  <Plus className="h-3.5 w-3.5" />
                  Add Department
                </Button>
              )}
            </div>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-left text-xs">
                <thead className="border-b border-border bg-muted/40 text-muted-foreground">
                  <tr>
                    <th className={cellPad}>Code</th>
                    <th className={cellPad}>Department Name</th>
                    <th className={cellPad}>Description</th>
                    <th className={cellPad}>Jobs (Open / Total)</th>
                    <th className={cellPad}>Status</th>
                    <th className={cellPad}>Updated</th>
                    <th className={`${cellPad} text-right`}>Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border">
                  {departments.map((dept) => (
                    <tr key={dept.id} className="hover:bg-muted/30">
                      <td className={`${cellPad} font-mono font-semibold text-foreground`}>
                        {dept.code}
                      </td>
                      <td className={`${cellPad} font-medium text-foreground`}>
                        {dept.name}
                      </td>
                      <td className={`${cellPad} max-w-xs truncate text-muted-foreground`}>
                        {dept.description || "—"}
                      </td>
                      <td className={cellPad}>
                        <button
                          type="button"
                          onClick={() => setDetailDeptId(dept.id)}
                          className="inline-flex items-center gap-1.5 font-medium text-primary hover:underline"
                        >
                          <Briefcase className="h-3.5 w-3.5" />
                          {dept.open_job_count} / {dept.job_count}
                        </button>
                      </td>
                      <td className={cellPad}>
                        <Badge variant={dept.is_active ? "success" : "outline"}>
                          {dept.is_active ? "Active" : "Inactive"}
                        </Badge>
                      </td>
                      <td className={`${cellPad} text-muted-foreground`}>
                        {formatDate(dept.updated_at)}
                      </td>
                      <td className={`${cellPad} text-right`}>
                        <div className="inline-flex items-center gap-1">
                          <Button
                            variant="ghost"
                            size="icon"
                            title="View associated jobs"
                            aria-label={`View jobs in ${dept.name}`}
                            onClick={() => setDetailDeptId(dept.id)}
                          >
                            <Eye className="h-3.5 w-3.5" />
                          </Button>
                          {isAdmin && (
                            <>
                              <Button
                                variant="ghost"
                                size="icon"
                                title="Edit department"
                                aria-label={`Edit ${dept.name}`}
                                onClick={() => openEditModal(dept)}
                              >
                                <Edit3 className="h-3.5 w-3.5" />
                              </Button>
                              <Button
                                variant="ghost"
                                size="icon"
                                title={dept.is_active ? "Deactivate" : "Activate"}
                                aria-label={`${
                                  dept.is_active ? "Deactivate" : "Activate"
                                } ${dept.name}`}
                                onClick={() => toggleActiveMutation.mutate(dept)}
                              >
                                <Power className="h-3.5 w-3.5" />
                              </Button>
                              <Button
                                variant="ghost"
                                size="icon"
                                title={
                                  dept.job_count > 0
                                    ? "Cannot delete department with linked jobs"
                                    : "Delete department"
                                }
                                aria-label={`Delete ${dept.name}`}
                                onClick={() => setDeleteTarget(dept)}
                              >
                                <Trash2 className="h-3.5 w-3.5 text-destructive" />
                              </Button>
                            </>
                          )}
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </CardContent>
      </Card>

      {/* Create / Edit Department Dialog */}
      <Dialog
        open={formOpen}
        onClose={() => {
          setFormOpen(false);
          setEditingDept(null);
        }}
        title={editingDept ? "Edit Department" : "Create Department"}
        description="Department codes must be unique uppercase identifiers (e.g., PROD, QUAL)."
      >
        <form
          onSubmit={form.handleSubmit((vals) => saveMutation.mutate(vals))}
          className="space-y-4"
        >
          <div>
            <label className="mb-1.5 block text-xs font-medium">Department Code</label>
            <Input
              placeholder="e.g. PROD"
              {...form.register("code")}
              className="uppercase"
            />
            {form.formState.errors.code && (
              <p className="mt-1 text-xs text-destructive">
                {form.formState.errors.code.message}
              </p>
            )}
          </div>

          <div>
            <label className="mb-1.5 block text-xs font-medium">Department Name</label>
            <Input placeholder="e.g. Production" {...form.register("name")} />
            {form.formState.errors.name && (
              <p className="mt-1 text-xs text-destructive">
                {form.formState.errors.name.message}
              </p>
            )}
          </div>

          <div>
            <label className="mb-1.5 block text-xs font-medium">Description</label>
            <textarea
              rows={3}
              placeholder="Scope and responsibilities of this department..."
              {...form.register("description")}
              className="w-full rounded-md border border-input bg-background px-3 py-2 text-sm text-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
            />
            {form.formState.errors.description && (
              <p className="mt-1 text-xs text-destructive">
                {form.formState.errors.description.message}
              </p>
            )}
          </div>

          <label className="flex items-center gap-2 text-xs font-medium">
            <input
              type="checkbox"
              {...form.register("is_active")}
              className="h-4 w-4 rounded border-input"
            />
            Department is active for new job openings
          </label>

          <div className="flex justify-end gap-2 pt-2">
            <Button
              type="button"
              variant="outline"
              onClick={() => {
                setFormOpen(false);
                setEditingDept(null);
              }}
            >
              Cancel
            </Button>
            <Button type="submit" disabled={saveMutation.isPending}>
              {saveMutation.isPending
                ? "Saving..."
                : editingDept
                ? "Save Changes"
                : "Create Department"}
            </Button>
          </div>
        </form>
      </Dialog>

      {/* Associated Job Openings Dialog */}
      <Dialog
        open={Boolean(detailDeptId)}
        onClose={() => setDetailDeptId(null)}
        title={deptDetail ? `${deptDetail.name} (${deptDetail.code})` : "Department Details"}
        description="Associated job openings in this department."
        maxWidthClass="max-w-2xl"
      >
        {detailLoading || !deptDetail ? (
          <div className="space-y-2">
            <Skeleton className="h-8 w-full" />
            <Skeleton className="h-8 w-full" />
          </div>
        ) : deptDetail.jobs.length === 0 ? (
          <p className="py-6 text-center text-xs text-muted-foreground">
            No job openings are currently associated with {deptDetail.name}.
          </p>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="border-b border-border bg-muted/40 text-muted-foreground">
                <tr>
                  <th className="px-3 py-2">Job Code</th>
                  <th className="px-3 py-2">Title</th>
                  <th className="px-3 py-2">Location</th>
                  <th className="px-3 py-2">Vacancies</th>
                  <th className="px-3 py-2">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-border">
                {deptDetail.jobs.map((job) => (
                  <tr key={job.id}>
                    <td className="px-3 py-2 font-mono">{job.job_code}</td>
                    <td className="px-3 py-2 font-medium">{job.title}</td>
                    <td className="px-3 py-2 text-muted-foreground">{job.work_location}</td>
                    <td className="px-3 py-2">{job.vacancies}</td>
                    <td className="px-3 py-2">
                      <Badge variant={job.status === "Open" ? "success" : "secondary"}>
                        {job.status}
                      </Badge>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Dialog>

      {/* Delete Confirmation Dialog */}
      <Dialog
        open={Boolean(deleteTarget)}
        onClose={() => setDeleteTarget(null)}
        title="Confirm Department Deletion"
        description="Departments with existing job openings cannot be deleted and must be deactivated instead."
      >
        {deleteTarget && (
          <div className="space-y-4">
            <p className="text-xs text-muted-foreground">
              Are you sure you want to permanently delete{" "}
              <span className="font-semibold text-foreground">
                {deleteTarget.name} ({deleteTarget.code})
              </span>
              ?
            </p>
            {deleteTarget.job_count > 0 && (
              <div className="rounded-md border border-amber-500/30 bg-amber-500/10 p-3 text-xs text-amber-800 dark:text-amber-300">
                This department currently has {deleteTarget.job_count} linked job opening(s).
                Deletion is blocked by policy; deactivate it instead.
              </div>
            )}
            <div className="flex justify-end gap-2">
              <Button variant="outline" onClick={() => setDeleteTarget(null)}>
                Cancel
              </Button>
              {deleteTarget.job_count > 0 ? (
                <Button
                  onClick={() => {
                    toggleActiveMutation.mutate(deleteTarget);
                    setDeleteTarget(null);
                  }}
                >
                  Deactivate Instead
                </Button>
              ) : (
                <Button
                  variant="destructive"
                  disabled={deleteMutation.isPending}
                  onClick={() => deleteMutation.mutate(deleteTarget.id)}
                >
                  {deleteMutation.isPending ? "Deleting..." : "Delete Department"}
                </Button>
              )}
            </div>
          </div>
        )}
      </Dialog>
    </div>
  );
}
