import { LightningElement } from 'lwc';

export default class ExperienceFooter extends LightningElement {
      supportLinks = [
        { label: 'Submit a Claim',      href: '/claims/new'    },
        { label: 'Track Claim Status',  href: '/claims/status' },
        { label: 'Warranty Coverage',   href: '/warranty'      },
        { label: 'Service Centres',     href: '/service'       },
        { label: 'Technical Support',   href: '/support'       },
    ];
 
    companyLinks = [
        { label: 'About VOLTIQ',   href: '/about'   },
        { label: 'Dealer Network', href: '/dealers' },
        { label: 'Newsroom',       href: '/news'    },
        { label: 'Careers',        href: '/careers' },
    ];
 
    legalLinks = [
        { label: 'Privacy Policy',  href: '/privacy'    },
        { label: 'Terms of Service',href: '/terms'      },
        { label: 'Warranty Terms',  href: '/warranty-terms' },
        { label: 'Cookie Policy',   href: '/cookies'    },
    ];
 
    get copyrightText() {
        const year = new Date().getFullYear();
        return `© ${year} VOLTIQ Automotive. All rights reserved.`;
    }
 
    handleLinkClick(event) {
        event.preventDefault();
        const label = event.currentTarget.dataset.label;
        this.dispatchEvent(new CustomEvent('footernavigation', {
            detail: { label },
            bubbles: true,
            composed: true
        }));
    }
}