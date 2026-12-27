import {
  BookMarked,
  Brain,
  ChevronLeft,
  ChevronRight,
  FileText,
  HelpCircle,
  Home,
  Layers,
  Library,
  Lightbulb,
  List,
  Menu,
  MessageSquare,
  Search,
  Settings,
  Shield,
  Tv,
} from "lucide-react";
import { useEffect, useState } from "react";
import { NavLink, Outlet, useLocation } from "react-router-dom";
import { apiGet } from "@/api/client";
import { LoggerPanel } from "@/components/layout/LoggerPanel";
import { Button } from "@/components/ui/button";
import { cn } from "@/lib/utils";

const nav = [
  { to: "/dashboard", label: "Home", icon: Home },
  { to: "/search", label: "Trope Search", icon: Lightbulb },
  { to: "/works", label: "Work Browser", icon: Library },
  { to: "/graph", label: "Trope Graph", icon: Layers },
  { to: "/conan", label: "Detective Conan", icon: Search },
  { to: "/britprocedurals", label: "Brit Procedurals", icon: Shield },
  { to: "/season", label: "In the Mirror", icon: Tv },
  { to: "/chat", label: "Chat", icon: MessageSquare },
  { to: "/ollama", label: "Ollama", icon: Brain },
  { to: "/pages", label: "Pages", icon: FileText },
  { to: "/log", label: "Log", icon: List },
  { to: "/settings", label: "Settings", icon: Settings },
  { to: "/help", label: "Help", icon: HelpCircle },
] as const;

/** null until the first answer. */
function useApiReachable() {
  const [reachable, setReachable] = useState<boolean | null>(null);
  useEffect(() => {
    const check = () =>
      apiGet("/api/health").then(
        () => setReachable(true),
        () => setReachable(false),
      );
    void check();
    const timer = setInterval(check, 5000);
    return () => clearInterval(timer);
  }, []);
  return reachable;
}

export function AppLayout() {
  const reachable = useApiReachable();
  const [open, setOpen] = useState(true);
  const [mobile, setMobile] = useState(false);
  const loc = useLocation();

  return (
    <div className="h-screen overflow-clip flex text-foreground">
      <aside
        className={cn(
          "hidden md:flex flex-col border-r border-border bg-card/40 backdrop-blur-xl h-screen sticky top-0 z-30 transition-all duration-300",
          open ? "w-64" : "w-[4.5rem]",
        )}
      >
        <div className="h-14 flex items-center gap-2 px-4 border-b border-border/60">
          <BookMarked className="h-8 w-8 text-primary shrink-0" />
          {open && (
            <div className="flex-1">
              <div className="font-bold leading-tight">tvtropes-mcp</div>
            </div>
          )}
          <Button variant="ghost" size="icon" className="shrink-0" onClick={() => setOpen(!open)}>
            {open ? <ChevronLeft className="h-4 w-4" /> : <ChevronRight className="h-4 w-4" />}
          </Button>
        </div>
        <nav className="flex-1 py-4 px-2 space-y-1 overflow-y-auto [&::-webkit-scrollbar]:hidden">
          {nav.map(({ to, label, icon: Icon }) => (
            <NavLink
              key={to}
              to={to}
              className={({ isActive }) =>
                cn(
                  "flex items-center gap-3 rounded-lg px-3 py-2 text-sm transition-colors",
                  isActive ? "bg-secondary text-secondary-foreground" : "hover:bg-muted/50",
                  !open && "justify-center px-2",
                )
              }
              title={!open ? label : undefined}
            >
              <Icon className="h-5 w-5 shrink-0" />
              {open && label}
            </NavLink>
          ))}
        </nav>
      </aside>

      {/* Mobile header */}
      <div className="md:hidden fixed top-0 left-0 right-0 z-50 h-12 border-b border-border bg-background/90 backdrop-blur flex items-center px-3 gap-2">
        <Button variant="ghost" size="icon" onClick={() => setMobile(!mobile)}>
          <Menu className="h-5 w-5" />
        </Button>
        <span className="font-semibold text-sm">tvtropes-mcp</span>
      </div>
      {mobile && (
        <div className="md:hidden fixed inset-0 z-40 bg-background/95 pt-14 px-3 pb-6 overflow-y-auto">
          {nav.map(({ to, label, icon: Icon }) => (
            <NavLink
              key={to}
              to={to}
              onClick={() => setMobile(false)}
              className={cn(
                "flex items-center gap-3 rounded-lg px-3 py-3 text-sm mb-1",
                loc.pathname === to ? "bg-secondary" : "hover:bg-muted/50",
              )}
            >
              <Icon className="h-5 w-5" />
              {label}
            </NavLink>
          ))}
        </div>
      )}

      {/* The key makes every page start at its top. */}
      <div
        key={loc.pathname}
        className="flex-1 flex flex-col min-w-0 overflow-y-auto pt-12 md:pt-0 pb-12"
      >
        <header className="hidden md:flex h-14 items-center border-b border-border/60 px-6 bg-background/40 backdrop-blur-sm sticky top-0 z-20">
          <div className="text-sm text-muted-foreground">
            <span
              className={cn(
                "inline-block h-2 w-2 rounded-full mr-2",
                reachable === null ? "bg-zinc-500" : reachable ? "bg-emerald-500" : "bg-red-500",
              )}
            />
            {reachable === null
              ? "Connecting..."
              : reachable
                ? "API reachable"
                : "API not reachable"}
          </div>
        </header>
        <main className="flex-1 p-4 md:p-6 max-w-6xl w-full mx-auto">
          <Outlet />
        </main>
      </div>

      <LoggerPanel />
    </div>
  );
}
