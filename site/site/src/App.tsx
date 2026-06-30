import React from 'react';
import { 
  Database, 
  Cloud, 
  PenTool, 
  ArrowRight, 
  CheckCircle2, 
  Zap,
  Shield,
  BarChart,
  Link as LinkIcon
} from 'lucide-react';
import { motion } from 'framer-motion';

const Navbar = () => (
  <nav className="flex items-center justify-between px-8 py-6 max-w-7xl mx-auto w-full">
    <div className="flex items-center gap-2">
      <div className="w-10 h-10 bg-indigo-600 rounded-lg flex items-center justify-center">
        <Zap className="text-white w-6 h-6" />
      </div>
      <span className="text-2xl font-bold tracking-tight text-gray-900">PipelineForge</span>
    </div>
    <div className="hidden md:flex items-center gap-8 text-sm font-medium text-gray-600">
      <a href="#services" className="hover:text-indigo-600 transition-colors">Services</a>
      <a href="#architecture" className="hover:text-indigo-600 transition-colors">Architecture</a>
      <a href="#contact" className="px-5 py-2.5 bg-gray-900 text-white rounded-full hover:bg-gray-800 transition-all">
        Get Started
      </a>
    </div>
  </nav>
);

const Hero = () => (
  <section className="relative pt-20 pb-32 overflow-hidden">
    <div className="max-w-7xl mx-auto px-8">
      <div className="text-center max-w-4xl mx-auto">
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.5 }}
        >
          <span className="inline-block px-4 py-1.5 mb-6 text-sm font-semibold tracking-wide text-indigo-600 uppercase bg-indigo-50 rounded-full">
            Full-Stack Automation Engineering
          </span>
          <h1 className="text-5xl md:text-7xl font-extrabold tracking-tight text-gray-900 mb-8 leading-[1.1]">
            Automate Your Infrastructure <br />
            <span className="text-transparent bg-clip-text bg-gradient-to-r from-indigo-600 to-violet-600">From Lead to Launch</span>
          </h1>
          <p className="text-xl text-gray-600 mb-10 max-w-2xl mx-auto leading-relaxed">
            We build and maintain the automation layer for high-growth B2B companies.
            Data pipelines, cloud infrastructure, and content networks—all under one roof.
          </p>
          <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
            <a href="#contact" className="w-full sm:w-auto px-8 py-4 bg-indigo-600 text-white rounded-xl font-bold text-lg hover:bg-indigo-700 transition-all shadow-lg shadow-indigo-200 flex items-center justify-center gap-2">
              Book a Strategy Call <ArrowRight className="w-5 h-5" />
            </a>
            <a href="#services" className="w-full sm:w-auto px-8 py-4 bg-white text-gray-700 border border-gray-200 rounded-xl font-bold text-lg hover:bg-gray-50 transition-all">
              Explore Our Services
            </a>
          </div>
        </motion.div>
      </div>
    </div>
    
    {/* Background Glow */}
    <div className="absolute top-0 left-1/2 -translate-x-1/2 w-full h-full -z-10">
      <div className="absolute top-[-10%] left-1/4 w-[500px] h-[500px] bg-indigo-100/50 rounded-full blur-3xl opacity-50" />
      <div className="absolute bottom-0 right-1/4 w-[500px] h-[500px] bg-violet-100/50 rounded-full blur-3xl opacity-50" />
    </div>
  </section>
);

const ServiceCard = ({ icon: Icon, title, description, features, color }: any) => (
  <motion.div 
    whileHover={{ y: -8 }}
    className="p-8 bg-white border border-gray-100 rounded-3xl shadow-sm hover:shadow-xl hover:shadow-gray-200/50 transition-all duration-300"
  >
    <div className={`w-14 h-14 rounded-2xl ${color} flex items-center justify-center mb-6`}>
      <Icon className="text-white w-7 h-7" />
    </div>
    <h3 className="text-2xl font-bold text-gray-900 mb-4">{title}</h3>
    <p className="text-gray-600 mb-8 leading-relaxed">
      {description}
    </p>
    <ul className="space-y-4">
      {features.map((feature: string, i: number) => (
        <li key={i} className="flex items-start gap-3">
          <CheckCircle2 className="w-5 h-5 text-green-500 mt-0.5 flex-shrink-0" />
          <span className="text-sm font-medium text-gray-700">{feature}</span>
        </li>
      ))}
    </ul>
  </motion.div>
);

const Services = () => {
  const services = [
    {
      icon: Database,
      title: "Data Pipeline",
      description: "Automated lead scraping, deduplication, and CRM enrichment so your sales team always works with fresh data.",
      features: [
        "Playwright-powered web scraping",
        "Fuzzy matching & deduplication",
        "HubSpot & Salesforce integration",
        "Automated data cleaning"
      ],
      color: "bg-blue-600"
    },
    {
      icon: Cloud,
      title: "DevOps Automation",
      description: "One-click multi-cloud environment setups with Terraform/Pulumi pipelines and CI/CD scaffolding.",
      features: [
        "AWS, GCP & Azure foundations",
        "GitHub Actions CI/CD",
        "Infrastructure as Code (IaC)",
        "Secrets & State management"
      ],
      color: "bg-indigo-600"
    },
    {
      icon: PenTool,
      title: "Content Operations",
      description: "Multi-platform publishing networks that sync content from your source of truth to all channels.",
      features: [
        "Markdown & Notion ingestion",
        "Social cross-posting (LinkedIn/X)",
        "Newsletter automation",
        "Centralized scheduling engine"
      ],
      color: "bg-violet-600"
    }
  ];

  return (
    <section id="services" className="py-32 bg-gray-50/50">
      <div className="max-w-7xl mx-auto px-8">
        <div className="text-center mb-20">
          <h2 className="text-4xl font-bold text-gray-900 mb-4">Our Core Service Lines</h2>
          <p className="text-lg text-gray-600 max-w-2xl mx-auto">
            We handle the engineering heavy lifting so you can focus on scaling your business.
          </p>
        </div>
        <div className="grid md:grid-cols-3 gap-8">
          {services.map((service, i) => (
            <ServiceCard key={i} {...service} />
          ))}
        </div>
      </div>
    </section>
  );
};

const Architecture = () => (
  <section id="architecture" className="py-32 bg-white">
    <div className="max-w-7xl mx-auto px-8">
      <div className="grid lg:grid-cols-2 gap-16 items-center">
        <div>
          <h2 className="text-4xl font-bold text-gray-900 mb-8">Built for Scale & Security</h2>
          <div className="space-y-8">
            <div className="flex gap-4">
              <div className="w-12 h-12 rounded-xl bg-green-100 flex items-center justify-center flex-shrink-0">
                <Shield className="w-6 h-6 text-green-600" />
              </div>
              <div>
                <h4 className="text-lg font-bold text-gray-900 mb-1">Secure by Design</h4>
                <p className="text-gray-600">Enterprise-grade secrets management and least-privilege IAM policies baked into every deployment.</p>
              </div>
            </div>
            <div className="flex gap-4">
              <div className="w-12 h-12 rounded-xl bg-blue-100 flex items-center justify-center flex-shrink-0">
                <BarChart className="w-6 h-6 text-blue-600" />
              </div>
              <div>
                <h4 className="text-lg font-bold text-gray-900 mb-1">Observable & Reliable</h4>
                <p className="text-gray-600">Integrated health checks, performance metrics, and automated alerts for every pipeline.</p>
              </div>
            </div>
            <div className="flex gap-4">
              <div className="w-12 h-12 rounded-xl bg-purple-100 flex items-center justify-center flex-shrink-0">
                <Zap className="w-6 h-6 text-purple-600" />
              </div>
              <div>
                <h4 className="text-lg font-bold text-gray-900 mb-1">High-Speed Delivery</h4>
                <p className="text-gray-600">Standardized modules allow us to ship production-ready foundations in days, not weeks.</p>
              </div>
            </div>
          </div>
        </div>
        <div className="relative">
          <div className="bg-gray-900 rounded-3xl p-8 text-white font-mono text-sm overflow-hidden shadow-2xl">
            <div className="flex gap-2 mb-6">
              <div className="w-3 h-3 rounded-full bg-red-500" />
              <div className="w-3 h-3 rounded-full bg-yellow-500" />
              <div className="w-3 h-3 rounded-full bg-green-500" />
            </div>
            <div className="space-y-2">
              <p className="text-indigo-400"># PipelineForge Automation Foundation</p>
              <p className="text-gray-500">module "networking" {'{'}</p>
              <p className="pl-4">source = "./modules/aws/networking"</p>
              <p className="pl-4">vpc_cidr = "10.0.0.0/16"</p>
              <p className="text-gray-500">{'}'}</p>
              <p className="text-gray-500">module "lead_pipeline" {'{'}</p>
              <p className="pl-4 text-gray-400"># Ingest → Clean → Dedup → CRM</p>
              <p className="pl-4">source = "pipelineforge/lead-pipeline/aws"</p>
              <p className="text-gray-500">{'}'}</p>
              <p className="text-gray-500">module "content_network" {'{'}</p>
              <p className="pl-4 text-gray-400"># Blog → Social → Newsletter</p>
              <p className="pl-4">source = "pipelineforge/content-ops"</p>
              <p className="text-gray-500">{'}'}</p>
            </div>
          </div>
          {/* Decorative element */}
          <div className="absolute -top-6 -right-6 w-32 h-32 bg-indigo-600/10 rounded-full blur-2xl -z-10" />
          <div className="absolute -bottom-6 -left-6 w-32 h-32 bg-violet-600/10 rounded-full blur-2xl -z-10" />
        </div>
      </div>
    </div>
  </section>
);

const Footer = () => (
  <footer id="contact" className="bg-gray-900 text-white py-20 px-8">
    <div className="max-w-7xl mx-auto">
      <div className="grid md:grid-cols-2 gap-16 mb-20">
        <div>
          <div className="flex items-center gap-2 mb-6">
            <Zap className="text-indigo-400 w-8 h-8" />
            <span className="text-2xl font-bold tracking-tight">PipelineForge</span>
          </div>
          <p className="text-gray-400 text-lg max-w-md mb-8 leading-relaxed">
            Full-stack automation engineering for companies that have outgrown manual processes. 
            We build the pipes so you can focus on the business.
          </p>
          <div className="flex items-center gap-6">
            <a href="#" className="text-gray-400 hover:text-white transition-colors"><LinkIcon /></a>
            <a href="#" className="text-gray-400 hover:text-white transition-colors"><LinkIcon /></a>
            <a href="#" className="text-gray-400 hover:text-white transition-colors"><LinkIcon /></a>
          </div>
        </div>
        <div className="bg-gray-800 p-8 rounded-3xl border border-gray-700">
          <h3 className="text-2xl font-bold mb-6">Ready to automate?</h3>
          <p className="text-gray-400 mb-8">Schedule a 15-minute engineering consult to see how we can help your team.</p>
          <button className="w-full py-4 bg-indigo-600 rounded-xl font-bold hover:bg-indigo-700 transition-all">
            Schedule a Consult
          </button>
        </div>
      </div>
      <div className="pt-10 border-t border-gray-800 text-gray-500 text-sm flex justify-between items-center">
        <p>© 2026 PipelineForge Engineering. All rights reserved.</p>
        <p>Built with React + Vite + Tailwind</p>
      </div>
    </div>
  </footer>
);

function App() {
  return (
    <div className="min-h-screen bg-white font-sans text-gray-900 selection:bg-indigo-100 selection:text-indigo-900">
      <Navbar />
      <Hero />
      <Services />
      <Architecture />
      <Footer />
    </div>
  );
}

export default App;
