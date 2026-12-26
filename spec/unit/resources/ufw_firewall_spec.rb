# frozen_string_literal: true

require 'spec_helper'

describe 'ufw_firewall' do
  step_into :ufw_firewall
  platform 'ubuntu', '24.04'
  default_attributes['firewall'] = { 'solution' => 'ufw' }

  context 'with explicit rules' do
    recipe do
      ufw_firewall 'default' do
        rules(
          [
            { 'http' => { 'port' => '80' } },
            { 'dns' => { 'port' => '53', 'protocol' => 'udp', 'action' => 'deny' } },
          ]
        )
      end
    end

    it { is_expected.to install_firewall('default') }
    it { is_expected.to create_firewall_rule('ssh').with(firewall_name: 'default', port: 22) }
    it { is_expected.to create_firewall_rule('http').with(firewall_name: 'default', command: :allow, port: 80) }
    it { is_expected.to create_firewall_rule('dns').with(firewall_name: 'default', command: :deny, port: 53, protocol: :udp) }
  end

  context 'with action :delete' do
    before do
      stub_command('command -v ufw >/dev/null 2>&1').and_return(true)
    end

    recipe do
      ufw_firewall 'default' do
        action :delete
      end
    end

    it { is_expected.to disable_firewall('default') }
    it { is_expected.to run_execute('reset default ufw rules') }
    it { is_expected.to purge_apt_package('ufw') }
  end

  context 'structured ports' do
    recipe do
      ufw_firewall 'default' do
        rules(
          dns: { protocol: :udp, source_port: '53', dest_port: '5353' },
          web: { port: ['80', 443, 443] },
          media: { port_range: '6000..6010', protocol: :tcp }
        )
      end
    end

    it { is_expected.to create_firewall_rule('dns').with(dest_port: 5353, source_port: 53) }
    it { is_expected.to create_firewall_rule('web').with(port: [80, 443]) }
    it { expect(chef_run.firewall_rule('media').port).to eq(6000..6010) }
  end

  [
    { port: '443x' }, { source_port: 0 }, { dest_port: 65_536 },
    { port: [] }, { port: (1..16).to_a }, { port: 80, dest_port: 81 },
    { port_range: '80..70', protocol: 'tcp' }, { port_range: '1..2..3', protocol: 'tcp' },
    { port_range: '1..2' }, { port: [80, 443], protocol: 'none' }
  ].each do |params|
    context "invalid ports #{params}" do
      recipe do
        ufw_firewall 'default' do
          rules(test: params)
        end
      end

      it { expect { chef_run }.to raise_error(ArgumentError, /port/) }
    end
  end

  context 'restricted management access' do
    recipe do
      ufw_firewall 'default' do
        ssh_port 2222
        ssh_sources ['192.0.2.0/24', '198.51.100.10', '198.51.100.10']
        ssh_destination '203.0.113.1'
        ssh_interface 'mgmt0'
        ssh_logging :connections
      end
    end

    it do
      is_expected.to create_firewall_rule('ssh 1').with(
        port: 2222, protocol: :tcp, source: '192.0.2.0/24', destination: '203.0.113.1',
        interface: 'mgmt0', logging: :connections
      )
    end

    it { is_expected.to create_firewall_rule('ssh 2').with(source: '198.51.100.10') }
    it { is_expected.not_to create_firewall_rule('ssh 3') }
    it { is_expected.not_to create_firewall_rule('ssh') }
  end

  context 'explicit empty SSH sources' do
    recipe do
      ufw_firewall 'default' do
        ssh_sources []
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /ssh_sources/) }
  end

  context 'disabled automatic access' do
    recipe do
      ufw_firewall 'default' do
        allow_ssh false
        ssh_sources ['2001:db8::1']
      end
    end

    it { is_expected.not_to create_firewall_rule('ssh 1') }
    it { is_expected.not_to create_firewall_rule('ssh') }
  end
end
